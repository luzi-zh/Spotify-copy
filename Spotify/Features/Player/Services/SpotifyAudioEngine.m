//
//  SpotifyAudioEngine.m
//  Spotify
//

#import "SpotifyAudioEngine.h"
#import <AVFoundation/AVFoundation.h>
#import "SpotifyPlaybackCopy.h"
#import "SpotifySongURLService.h"

static const NSTimeInterval SpotifyAudioProgressInterval = 0.5;
static void * const SpotifyAudioEngineKVOContext = (void *)&SpotifyAudioEngineKVOContext;

@interface SpotifyAudioEngine ()

@property (nonatomic, assign, readwrite) NSTimeInterval currentTime;
@property (nonatomic, assign, readwrite) NSTimeInterval duration;
@property (nonatomic, assign, readwrite, getter=isTrialPreview) BOOL trialPreview;
@property (nonatomic, assign, readwrite) NSTimeInterval trialDuration;
@property (nonatomic, strong) SpotifySongURLService *songURLService;
@property (nonatomic, strong, nullable) SpotifyTrack *currentTrack;
@property (nonatomic, strong, nullable) AVPlayer *player;
@property (nonatomic, strong, nullable) AVPlayerItem *playerItem;
@property (nonatomic, strong, nullable) id timeObserver;
@property (nonatomic, assign) BOOL observingPlayer;
@property (nonatomic, assign) BOOL observingPlayerItem;
@property (nonatomic, assign) BOOL requestedAutoplay;
@property (nonatomic, assign) BOOL URLRequestInFlight;
@property (nonatomic, assign) BOOL failureReported;
@property (nonatomic, assign) NSUInteger loadSerial;

@end

@implementation SpotifyAudioEngine

@synthesize progressHandler = _progressHandler;
@synthesize stateHandler = _stateHandler;
@synthesize URLFailureHandler = _URLFailureHandler;
@synthesize playbackFailureHandler = _playbackFailureHandler;
@synthesize endHandler = _endHandler;

- (instancetype)init {
    return [self initWithSongURLService:[[SpotifySongURLService alloc] init]];
}

- (instancetype)initWithSongURLService:(SpotifySongURLService *)songURLService {
    self = [super init];
    if (self) {
        _songURLService = songURLService;
        _currentTime = 0.0;
        _duration = 0.0;
    }
    return self;
}

- (void)dealloc {
    [self tearDownPlayer];
    [self.songURLService cancel];
}

- (BOOL)isPlaying {
    if (self.player != nil) {
        AVPlayerTimeControlStatus status = self.player.timeControlStatus;
        if (status == AVPlayerTimeControlStatusPlaying) {
            return YES;
        }
        return status == AVPlayerTimeControlStatusWaitingToPlayAtSpecifiedRate &&
               self.requestedAutoplay;
    }
    return self.requestedAutoplay && self.URLRequestInFlight;
}

- (void)loadTrack:(SpotifyTrack *)track autoplay:(BOOL)autoplay {
    if (track == nil) {
        [self stop];
        return;
    }

    if (self.currentTrack != nil && [self.currentTrack isEqual:track]) {
        if (self.playerItem != nil || self.URLRequestInFlight) {
            if (autoplay) {
                [self play];
            } else {
                [self pause];
            }
            return;
        }
        self.currentTrack = track;
        self.requestedAutoplay = autoplay;
        if (autoplay) {
            [self play];
        } else {
            [self notifyStateChanged];
            [self notifyProgressChanged];
        }
        return;
    }

    self.loadSerial++;
    [self.songURLService cancel];
    [self tearDownPlayer];
    self.currentTrack = track;
    self.currentTime = 0.0;
    self.duration = MAX(1.0, (NSTimeInterval)track.durationSeconds);
    self.trialPreview = NO;
    self.trialDuration = 0.0;
    self.requestedAutoplay = autoplay;
    self.URLRequestInFlight = NO;
    self.failureReported = NO;

    if (autoplay) {
        [self requestURLAndPreparePlayerForTrack:track];
    } else {
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }
}

- (void)play {
    if (self.currentTrack == nil) {
        return;
    }
    self.requestedAutoplay = YES;
    if (self.playerItem != nil && self.playerItem.status == AVPlayerItemStatusFailed) {
        [self tearDownPlayer];
        self.failureReported = NO;
        [self requestURLAndPreparePlayerForTrack:self.currentTrack];
        return;
    }
    if (self.playerItem != nil) {
        [self activateAudioSessionForPlayback];
        [self.player play];
        return;
    }
    if (!self.URLRequestInFlight) {
        [self requestURLAndPreparePlayerForTrack:self.currentTrack];
    }
}

- (void)pause {
    self.requestedAutoplay = NO;
    [self.player pause];
    if (self.playerItem == nil && self.URLRequestInFlight) {
        self.URLRequestInFlight = NO;
        self.loadSerial++;
        [self.songURLService cancel];
    }
    [self notifyStateChanged];
    [self notifyProgressChanged];
}

- (void)seekToTime:(NSTimeInterval)time {
    if (self.player == nil || self.playerItem == nil) {
        self.currentTime = MAX(0.0, time);
        [self notifyProgressChanged];
        return;
    }

    NSTimeInterval upperBound = self.duration > 0.0 ? self.duration : time;
    NSTimeInterval targetTime = MIN(MAX(0.0, time), upperBound);
    CMTime target = CMTimeMakeWithSeconds(targetTime, NSEC_PER_SEC);
    NSUInteger seekSerial = self.loadSerial;
    __weak typeof(self) weakSelf = self;
    [self.player seekToTime:target
            toleranceBefore:kCMTimeZero
             toleranceAfter:kCMTimeZero
          completionHandler:^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || !finished || seekSerial != self.loadSerial) {
                return;
            }
            self.currentTime = targetTime;
            [self updateDurationFromPlayer];
            [self notifyProgressChanged];
        });
    }];
}

- (void)setRate:(float)rate {
    if (rate > 0.0f && self.playerItem == nil) {
        [self play];
        return;
    }
    self.player.rate = rate;
    [self notifyStateChanged];
}

- (void)synchronizePlaybackTime {
    if (self.player == nil || self.playerItem == nil) {
        return;
    }
    CMTime playerTime = self.player.currentTime;
    if (CMTIME_IS_NUMERIC(playerTime) && !CMTIME_IS_INDEFINITE(playerTime)) {
        NSTimeInterval currentTime = CMTimeGetSeconds(playerTime);
        if (isfinite(currentTime)) {
            self.currentTime = MAX(0.0, currentTime);
        }
    }
    [self updateDurationFromPlayer];
}

- (void)stop {
    self.loadSerial++;
    [self.songURLService cancel];
    [self tearDownPlayer];
    self.currentTrack = nil;
    self.currentTime = 0.0;
    self.duration = 0.0;
    self.trialPreview = NO;
    self.trialDuration = 0.0;
    self.requestedAutoplay = NO;
    self.URLRequestInFlight = NO;
    self.failureReported = NO;
    [self notifyStateChanged];
    [self notifyProgressChanged];
}

- (void)requestURLAndPreparePlayerForTrack:(SpotifyTrack *)track {
    self.URLRequestInFlight = YES;
    NSUInteger requestSerial = self.loadSerial;
    __weak typeof(self) weakSelf = self;
    [self.songURLService
        fetchPlaybackURLForTrack:track
                      completion:^(NSURL *audioURL, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || requestSerial != self.loadSerial ||
            self.currentTrack == nil || ![self.currentTrack isEqual:track]) {
            return;
        }
        self.URLRequestInFlight = NO;
        if (error != nil || audioURL == nil) {
            self.requestedAutoplay = NO;
            [self notifyStateChanged];
            if (self.URLFailureHandler) {
                self.URLFailureHandler(error ?: [self errorWithMessage:
                    SpotifyPlaybackCopyMissingURL]);
            }
            return;
        }
        if (!self.requestedAutoplay) {
            [self notifyStateChanged];
            [self notifyProgressChanged];
            return;
        }
        self.trialPreview = self.songURLService.isLastResolvedTrialPreview;
        self.trialDuration = self.songURLService.lastResolvedTrialDuration;
        if (self.trialPreview) {
            [self notifyStateChanged];
        }
        [self preparePlayerWithURL:audioURL];
    }];
}

- (void)preparePlayerWithURL:(NSURL *)URL {
    [self tearDownPlayer];
    self.failureReported = NO;

    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:URL];
    AVPlayer *player = [AVPlayer playerWithPlayerItem:item];
    self.player = player;
    self.playerItem = item;

    [item addObserver:self
           forKeyPath:NSStringFromSelector(@selector(status))
              options:NSKeyValueObservingOptionNew
              context:SpotifyAudioEngineKVOContext];
    self.observingPlayerItem = YES;
    [player addObserver:self
             forKeyPath:NSStringFromSelector(@selector(timeControlStatus))
                options:NSKeyValueObservingOptionNew
                context:SpotifyAudioEngineKVOContext];
    self.observingPlayer = YES;

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(playerItemDidPlayToEnd:)
                   name:AVPlayerItemDidPlayToEndTimeNotification
                 object:item];
    [center addObserver:self
               selector:@selector(playerItemFailedToPlayToEnd:)
                   name:AVPlayerItemFailedToPlayToEndTimeNotification
                 object:item];

    CMTime interval = CMTimeMakeWithSeconds(SpotifyAudioProgressInterval, NSEC_PER_SEC);
    __weak typeof(self) weakSelf = self;
    __weak AVPlayer *weakPlayer = player;
    self.timeObserver =
        [player addPeriodicTimeObserverForInterval:interval
                                            queue:dispatch_get_main_queue()
                                       usingBlock:^(CMTime time) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || self.player != weakPlayer) {
            return;
        }
        [self updateDurationFromPlayer];
        NSTimeInterval currentTime = CMTimeGetSeconds(time);
        if (isfinite(currentTime)) {
            self.currentTime = MAX(0.0, currentTime);
        }
        [self notifyProgressChanged];
    }];

    [self updateDurationFromPlayer];
    if (self.requestedAutoplay) {
        [self activateAudioSessionForPlayback];
        [player play];
    }
    [self notifyProgressChanged];
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context {
    if (context != SpotifyAudioEngineKVOContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }

    dispatch_block_t handleObservation = ^{
        if (object == self.playerItem &&
            [keyPath isEqualToString:NSStringFromSelector(@selector(status))]) {
            [self handlePlayerItemStatusChange];
            return;
        }
        if (object == self.player &&
            [keyPath isEqualToString:NSStringFromSelector(@selector(timeControlStatus))]) {
            [self handlePlayerTimeControlStatusChange];
        }
    };

    if ([NSThread isMainThread]) {
        handleObservation();
    } else {
        dispatch_async(dispatch_get_main_queue(), handleObservation);
    }
}

- (void)handlePlayerItemStatusChange {
    switch (self.playerItem.status) {
        case AVPlayerItemStatusReadyToPlay:
            [self updateDurationFromPlayer];
            if (self.requestedAutoplay &&
                self.player.timeControlStatus == AVPlayerTimeControlStatusPaused) {
                [self activateAudioSessionForPlayback];
                [self.player play];
            }
            if (self.player.timeControlStatus == AVPlayerTimeControlStatusPlaying) {
                [self notifyStateChanged];
            }
            [self notifyProgressChanged];
            break;
        case AVPlayerItemStatusFailed:
            [self handlePlaybackFailure:self.playerItem.error];
            break;
        case AVPlayerItemStatusUnknown:
            break;
    }
}

- (void)handlePlayerTimeControlStatusChange {
    AVPlayerTimeControlStatus status = self.player.timeControlStatus;
    if (status == AVPlayerTimeControlStatusWaitingToPlayAtSpecifiedRate) {
        return;
    }
    if (status == AVPlayerTimeControlStatusPaused &&
        self.requestedAutoplay &&
        self.playerItem.status == AVPlayerItemStatusUnknown) {
        return;
    }
    [self notifyStateChanged];
}

- (void)playerItemDidPlayToEnd:(NSNotification *)notification {
    dispatch_block_t handleEnd = ^{
        if (notification.object != self.playerItem) {
            return;
        }
        [self updateDurationFromPlayer];
        self.currentTime = self.duration;
        [self notifyProgressChanged];
        if (self.endHandler) {
            self.endHandler();
        }
    };
    if ([NSThread isMainThread]) {
        handleEnd();
    } else {
        dispatch_async(dispatch_get_main_queue(), handleEnd);
    }
}

- (void)playerItemFailedToPlayToEnd:(NSNotification *)notification {
    dispatch_block_t handleFailure = ^{
        if (notification.object != self.playerItem) {
            return;
        }
        NSError *error = notification.userInfo[AVPlayerItemFailedToPlayToEndTimeErrorKey];
        [self handlePlaybackFailure:error];
    };
    if ([NSThread isMainThread]) {
        handleFailure();
    } else {
        dispatch_async(dispatch_get_main_queue(), handleFailure);
    }
}

- (void)handlePlaybackFailure:(nullable NSError *)error {
    if (self.failureReported) {
        return;
    }
    self.failureReported = YES;
    self.requestedAutoplay = NO;
    [self.player pause];
    self.currentTime = 0.0;
    [self notifyStateChanged];
    [self notifyProgressChanged];
    if (self.playbackFailureHandler) {
        self.playbackFailureHandler(error ?: [self errorWithMessage:
            SpotifyPlaybackCopyPlaybackFailed]);
    }
}

- (void)updateDurationFromPlayer {
    CMTime playerDuration = self.playerItem.duration;
    if (CMTIME_IS_NUMERIC(playerDuration) && !CMTIME_IS_INDEFINITE(playerDuration)) {
        NSTimeInterval duration = CMTimeGetSeconds(playerDuration);
        if (isfinite(duration) && duration > 0.0) {
            self.duration = duration;
            return;
        }
    }
    if (self.currentTrack != nil) {
        self.duration = MAX(1.0, (NSTimeInterval)self.currentTrack.durationSeconds);
    }
}

- (void)activateAudioSessionForPlayback {
    NSError *error = nil;
    [[AVAudioSession sharedInstance] setActive:YES error:&error];
}

- (void)tearDownPlayer {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center removeObserver:self
                      name:AVPlayerItemDidPlayToEndTimeNotification
                    object:self.playerItem];
    [center removeObserver:self
                      name:AVPlayerItemFailedToPlayToEndTimeNotification
                    object:self.playerItem];

    if (self.timeObserver != nil && self.player != nil) {
        [self.player removeTimeObserver:self.timeObserver];
        self.timeObserver = nil;
    }
    if (self.observingPlayerItem && self.playerItem != nil) {
        [self.playerItem removeObserver:self
                             forKeyPath:NSStringFromSelector(@selector(status))
                                context:SpotifyAudioEngineKVOContext];
        self.observingPlayerItem = NO;
    }
    if (self.observingPlayer && self.player != nil) {
        [self.player removeObserver:self
                         forKeyPath:NSStringFromSelector(@selector(timeControlStatus))
                            context:SpotifyAudioEngineKVOContext];
        self.observingPlayer = NO;
    }

    [self.player pause];
    [self.player replaceCurrentItemWithPlayerItem:nil];
    self.player = nil;
    self.playerItem = nil;
}

- (void)notifyProgressChanged {
    if (self.progressHandler) {
        self.progressHandler(self.currentTime, self.duration);
    }
}

- (void)notifyStateChanged {
    if (self.stateHandler) {
        self.stateHandler(self.isPlaying);
    }
}

- (NSError *)errorWithMessage:(NSString *)message {
    return [NSError errorWithDomain:@"SpotifyAudioEngineErrorDomain"
                               code:1
                           userInfo:@{NSLocalizedDescriptionKey : message}];
}

@end
