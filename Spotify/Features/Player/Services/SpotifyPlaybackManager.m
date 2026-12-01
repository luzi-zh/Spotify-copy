//
//  SpotifyPlaybackManager.m
//  Spotify
//

#import "SpotifyPlaybackManager.h"
#import "SpotifyAudioEngine.h"
#import "SpotifyAudioEngineProtocol.h"
#import "SpotifyContentCopy.h"
#import "SpotifyLikedTrackStore.h"
#import "SpotifyPlaybackCopy.h"
#import "SpotifyPlaybackQueueState.h"
#import "SpotifyRecentTrackStore.h"

NSNotificationName const SpotifyPlaybackStateDidChangeNotification =
    @"SpotifyPlaybackStateDidChangeNotification";
NSNotificationName const SpotifyPlaybackProgressDidChangeNotification =
    @"SpotifyPlaybackProgressDidChangeNotification";
NSNotificationName const SpotifyPlaybackLibraryDidChangeNotification =
    @"SpotifyPlaybackLibraryDidChangeNotification";
NSNotificationName const SpotifyPlaybackErrorDidOccurNotification =
    @"SpotifyPlaybackErrorDidOccurNotification";

static NSString * const SpotifyShuffleDefaultsKey = @"SpotifyPlaybackShuffle";
static NSString * const SpotifyRepeatDefaultsKey = @"SpotifyPlaybackRepeat";
static NSString * const SpotifyPlaybackManagerErrorDomain =
    @"SpotifyPlaybackManagerErrorDomain";

@interface SpotifyPlaybackManager ()

@property (nonatomic, assign, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, assign, readwrite) NSTimeInterval currentTime;
@property (nonatomic, assign, readwrite) SpotifyPlaybackRepeatMode repeatMode;
@property (nonatomic, assign, readwrite) SpotifyLikedTracksSource likedTracksSource;
@property (nonatomic, strong) SpotifyPlaybackQueueState *queueState;
@property (nonatomic, strong) SpotifyLikedTrackStore *likedTrackStore;
@property (nonatomic, strong) SpotifyRecentTrackStore *recentTrackStore;
@property (nonatomic, copy, nullable) NSString *lastRecordedTrackKey;
@property (nonatomic, strong) id<SpotifyAudioEngineProtocol> audioEngine;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, assign) NSUInteger consecutiveURLFailureCount;
@property (nonatomic, assign) NSInteger stateMutationDepth;
@property (nonatomic, assign) BOOL pendingStateNotification;
@property (nonatomic, assign) BOOL pendingProgressNotification;
@property (nonatomic, assign) BOOL audioEngineStopped;

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                       userDefaults:(NSUserDefaults *)userDefaults;
- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                       userDefaults:(NSUserDefaults *)userDefaults
                    likedTrackStore:(SpotifyLikedTrackStore *)likedTrackStore;

@end

@implementation SpotifyPlaybackManager

+ (instancetype)sharedManager {
    static SpotifyPlaybackManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[self alloc] init];
    });
    return manager;
}

- (instancetype)init {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    return [self initWithAudioEngine:[[SpotifyAudioEngine alloc] init]
                        userDefaults:defaults
                     likedTrackStore:[[SpotifyLikedTrackStore alloc] init]];
}

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                       userDefaults:(NSUserDefaults *)userDefaults {
    SpotifyLikedTrackStore *likedTrackStore;
    if (userDefaults == [NSUserDefaults standardUserDefaults]) {
        likedTrackStore = [[SpotifyLikedTrackStore alloc] init];
    } else {
        NSString *fileName =
            [NSString stringWithFormat:@"spotify-liked-tracks-%@.json", NSUUID.UUID.UUIDString];
        NSURL *tempURL = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES]
            URLByAppendingPathComponent:fileName];
        likedTrackStore = [[SpotifyLikedTrackStore alloc] initWithStorageURL:tempURL
                                                                userDefaults:userDefaults];
    }
    return [self initWithAudioEngine:audioEngine
                        userDefaults:userDefaults
                     likedTrackStore:likedTrackStore];
}

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                       userDefaults:(NSUserDefaults *)userDefaults
                    likedTrackStore:(SpotifyLikedTrackStore *)likedTrackStore {
    self = [super init];
    if (self) {
        _audioEngine = audioEngine;
        _defaults = userDefaults;
        BOOL shuffleEnabled = [userDefaults boolForKey:SpotifyShuffleDefaultsKey];
        _queueState = [[SpotifyPlaybackQueueState alloc] initWithShuffleEnabled:shuffleEnabled
                                                           randomIndexGenerator:nil];
        _likedTrackStore = likedTrackStore;
        _currentTime = 0.0;
        _playing = NO;
        _repeatMode = MAX(SpotifyPlaybackRepeatModeOff,
                          MIN(SpotifyPlaybackRepeatModeOne,
                              [userDefaults integerForKey:SpotifyRepeatDefaultsKey]));
        NSString *recentDBPath = userDefaults == [NSUserDefaults standardUserDefaults]
            ? nil
            : [NSTemporaryDirectory() stringByAppendingPathComponent:
                [NSString stringWithFormat:@"spotify-recent-%@.db", NSUUID.UUID.UUIDString]];
        _recentTrackStore = recentDBPath.length > 0
            ? [[SpotifyRecentTrackStore alloc] initWithDatabasePath:recentDBPath
                                                       userDefaults:userDefaults]
            : [[SpotifyRecentTrackStore alloc] init];
        [self bindAudioEngine];
    }
    return self;
}

- (void)dealloc {
    [self.audioEngine stop];
}

- (void)bindAudioEngine {
    __weak typeof(self) weakSelf = self;
    self.audioEngine.progressHandler =
        ^(NSTimeInterval currentTime, NSTimeInterval duration) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || self.currentTrack == nil) {
            return;
        }
        (void)duration;
        self.currentTime = MAX(0.0, currentTime);
        [self notifyProgressChanged];
    };
    self.audioEngine.stateHandler = ^(BOOL playing) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.playing = playing;
        if (playing) {
            self.consecutiveURLFailureCount = 0;
        }
        [self notifyStateChanged];
    };
    self.audioEngine.URLFailureHandler = ^(NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self handleURLFailure:error];
    };
    self.audioEngine.playbackFailureHandler = ^(NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self handlePlaybackFailure:error];
    };
    self.audioEngine.endHandler = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self advanceToNextTrackAutomatically:YES];
    };
}

#pragma mark - Queue & Playback State

- (SpotifyTrack *)currentTrack {
    return self.queueState.currentTrack;
}

- (NSArray<SpotifyTrack *> *)sourceQueue {
    return self.queueState.sourceQueue;
}

- (NSArray<NSNumber *> *)playOrder {
    return self.queueState.playOrder;
}

- (NSArray<SpotifyTrack *> *)queue {
    return self.queueState.queue;
}

- (NSInteger)currentIndex {
    return self.queueState.currentIndex;
}

- (BOOL)isShuffleEnabled {
    return self.queueState.isShuffleEnabled;
}

- (BOOL)canPlayNext {
    return [self.queueState canStepNextWithRepeatMode:self.repeatMode];
}

- (BOOL)canPlayPrevious {
    return [self.queueState canStepPreviousWithRepeatMode:self.repeatMode];
}

- (NSArray<SpotifyTrack *> *)recentTracks {
    return self.recentTrackStore.tracks;
}

- (NSArray<SpotifyTrack *> *)likedTracks {
    return self.likedTrackStore.tracks;
}

- (NSString *)likedTracksSourceDescription {
    return self.likedTracksSource == SpotifyLikedTracksSourceCloud
        ? SpotifyCopyLikedSourceCloud
        : SpotifyCopyLikedSourceLocal;
}

- (NSTimeInterval)duration {
    NSTimeInterval engineDuration = self.audioEngine.duration;
    if (isfinite(engineDuration) && engineDuration > 0.0) {
        return engineDuration;
    }
    return MAX(1.0, self.currentTrack.durationSeconds);
}

- (CGFloat)progress {
    if (!self.currentTrack) {
        return 0.0;
    }
    return MIN(1.0, MAX(0.0, self.currentTime / self.duration));
}

- (BOOL)isCurrentTrackTrialPreview {
    return self.currentTrack != nil && self.audioEngine.isTrialPreview;
}

- (NSTimeInterval)currentTrackTrialDuration {
    if (self.currentTrack == nil || !self.audioEngine.isTrialPreview) {
        return 0.0;
    }
    return self.audioEngine.trialDuration;
}

#pragma mark - Queue Operations

- (void)loadQueue:(NSArray<SpotifyTrack *> *)queue
       startIndex:(NSInteger)startIndex
         autoplay:(BOOL)autoplay {
    [self performStateMutation:^{
        if (queue.count == 0) {
            [self stopAudioEngine];
            [self.queueState loadTracks:@[] startIndex:0];
            self.currentTime = 0.0;
            self.playing = NO;
            self.consecutiveURLFailureCount = 0;
            [self notifyStateChanged];
            [self notifyProgressChanged];
            return;
        }

        NSInteger safeIndex = MAX(0, MIN(startIndex, (NSInteger)queue.count - 1));
        SpotifyTrack *nextTrack = queue[(NSUInteger)safeIndex];
        BOOL isSameTrack = self.currentTrack && [self.currentTrack isEqual:nextTrack];

        [self.queueState loadTracks:queue startIndex:safeIndex];
        if (!isSameTrack) {
            self.currentTime = 0.0;
            self.consecutiveURLFailureCount = 0;
        }

        self.playing = autoplay;
        if (autoplay) {
            [self recordListeningHistoryForTrack:self.currentTrack];
        }
        [self loadCurrentTrackInAudioEngineWithAutoplay:autoplay];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)playShuffledQueue:(NSArray<SpotifyTrack *> *)queue {
    [self performStateMutation:^{
        if (queue.count == 0) {
            [self stopAudioEngine];
            [self.queueState loadTracks:@[] startIndex:0];
            self.currentTime = 0.0;
            self.playing = NO;
            self.consecutiveURLFailureCount = 0;
            [self notifyStateChanged];
            [self notifyProgressChanged];
            return;
        }

        [self.queueState loadShuffledTracks:queue];
        [self.defaults setBool:YES forKey:SpotifyShuffleDefaultsKey];
        self.currentTime = 0.0;
        self.consecutiveURLFailureCount = 0;
        self.playing = YES;
        [self recordListeningHistoryForTrack:self.currentTrack];
        [self loadCurrentTrackInAudioEngineWithAutoplay:YES];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)playTrack:(SpotifyTrack *)track inQueue:(NSArray<SpotifyTrack *> *)queue {
    NSUInteger index = [queue indexOfObject:track];
    if (index == NSNotFound) {
        index = 0;
        queue = @[track];
    }

    if (self.currentTrack && [self.currentTrack isEqual:track] &&
        ([self.queue isEqualToArray:queue] || [self.sourceQueue isEqualToArray:queue])) {
        [self play];
        return;
    }

    [self loadQueue:queue startIndex:(NSInteger)index autoplay:YES];
}

- (void)playTrackAtIndex:(NSInteger)index {
    [self performStateMutation:^{
        if (![self.queueState selectIndex:index]) {
            return;
        }
        self.currentTime = 0.0;
        self.consecutiveURLFailureCount = 0;
        self.playing = YES;
        [self recordListeningHistoryForTrack:self.currentTrack];
        [self loadCurrentTrackInAudioEngineWithAutoplay:YES];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)insertTrackNext:(SpotifyTrack *)track {
    if (track == nil) {
        return;
    }
    if (self.queueState.count == 0) {
        [self loadQueue:@[track] startIndex:0 autoplay:NO];
        return;
    }
    [self performStateMutation:^{
        if ([self.queueState insertTrackNext:track]) {
            [self notifyStateChanged];
        }
    }];
}

- (void)addTrackToQueue:(SpotifyTrack *)track {
    if (track == nil) {
        return;
    }
    [self addTracksToQueue:@[track]];
}

- (void)addTracksToQueue:(NSArray<SpotifyTrack *> *)tracks {
    if (tracks.count == 0) {
        return;
    }
    if (self.queueState.count == 0) {
        [self loadQueue:tracks startIndex:0 autoplay:NO];
        return;
    }
    [self performStateMutation:^{
        if ([self.queueState appendTracks:tracks]) {
            [self notifyStateChanged];
        }
    }];
}

- (BOOL)removeTrackAtIndex:(NSInteger)index {
    __block BOOL removed = NO;
    [self performStateMutation:^{
        BOOL wasPlaying = self.isPlaying;
        SpotifyPlaybackQueueRemoveOutcome outcome =
            [self.queueState removeTrackAtIndex:index repeatMode:self.repeatMode];
        switch (outcome) {
            case SpotifyPlaybackQueueRemoveOutcomeInvalid:
                removed = NO;
                return;
            case SpotifyPlaybackQueueRemoveOutcomeRemovedOther:
                removed = YES;
                [self notifyStateChanged];
                return;
            case SpotifyPlaybackQueueRemoveOutcomeEmptied:
                removed = YES;
                [self stopAudioEngine];
                self.currentTime = 0.0;
                self.playing = NO;
                self.consecutiveURLFailureCount = 0;
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            case SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent:
                removed = YES;
                self.currentTime = 0.0;
                self.consecutiveURLFailureCount = 0;
                self.playing = wasPlaying;
                if (wasPlaying) {
                    [self recordListeningHistoryForTrack:self.currentTrack];
                }
                [self loadCurrentTrackInAudioEngineWithAutoplay:wasPlaying];
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            case SpotifyPlaybackQueueRemoveOutcomeClampedCurrent:
                removed = YES;
                self.currentTime = 0.0;
                self.consecutiveURLFailureCount = 0;
                self.playing = NO;
                [self loadCurrentTrackInAudioEngineWithAutoplay:NO];
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
        }
    }];
    return removed;
}

- (BOOL)moveTrackFromIndex:(NSInteger)fromIndex toIndex:(NSInteger)toIndex {
    __block BOOL moved = NO;
    [self performStateMutation:^{
        moved = [self.queueState moveTrackFromIndex:fromIndex toIndex:toIndex];
        if (moved) {
            [self notifyStateChanged];
        }
    }];
    return moved;
}

- (void)clearUpcoming {
    [self performStateMutation:^{
        if ([self.queueState clearUpcoming]) {
            [self notifyStateChanged];
        }
    }];
}

#pragma mark - Transport & Mode Controls

- (void)play {
    if (!self.currentTrack) {
        return;
    }
    [self performStateMutation:^{
        if (self.audioEngineStopped) {
            self.currentTime = 0.0;
            self.consecutiveURLFailureCount = 0;
            self.playing = YES;
            [self recordListeningHistoryForTrack:self.currentTrack];
            [self loadCurrentTrackInAudioEngineWithAutoplay:YES];
            [self notifyStateChanged];
            [self notifyProgressChanged];
            return;
        }
        if (self.currentTime >= self.duration) {
            self.currentTime = 0.0;
            [self.audioEngine seekToTime:0.0];
        }
        self.playing = YES;
        [self recordListeningHistoryForTrack:self.currentTrack];
        [self.audioEngine play];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)pause {
    [self performStateMutation:^{
        self.playing = NO;
        [self.audioEngine pause];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)togglePlayback {
    if (self.isPlaying) {
        [self pause];
    } else {
        [self play];
    }
}

- (void)seekToTime:(NSTimeInterval)time {
    if (!self.currentTrack) {
        return;
    }
    self.currentTime = MIN(MAX(0.0, time), self.duration);
    [self.audioEngine seekToTime:self.currentTime];
    [self notifyProgressChanged];
}

- (void)synchronizePlaybackTime {
    if (self.currentTrack == nil) {
        return;
    }
    [self performStateMutation:^{
        [self.audioEngine synchronizePlaybackTime];
        NSTimeInterval engineTime = self.audioEngine.currentTime;
        if (isfinite(engineTime)) {
            self.currentTime = MIN(MAX(0.0, engineTime), self.duration);
        }
        self.playing = self.audioEngine.isPlaying;
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)playNext {
    [self advanceToNextTrackAutomatically:NO];
}

- (void)playPrevious {
    [self performStateMutation:^{
        SpotifyPlaybackQueueStepOutcome outcome =
            [self.queueState stepPreviousWithRepeatMode:self.repeatMode
                                            currentTime:self.currentTime];
        switch (outcome) {
            case SpotifyPlaybackQueueStepOutcomeNone:
            case SpotifyPlaybackQueueStepOutcomeEndedAtBoundary:
                return;
            case SpotifyPlaybackQueueStepOutcomeRestartCurrent:
                self.currentTime = 0.0;
                [self.audioEngine seekToTime:0.0];
                [self notifyProgressChanged];
                return;
            case SpotifyPlaybackQueueStepOutcomeMovedToTrack: {
                BOOL autoplay = self.isPlaying;
                self.currentTime = 0.0;
                self.consecutiveURLFailureCount = 0;
                self.playing = autoplay;
                [self recordListeningHistoryForTrack:self.currentTrack];
                [self loadCurrentTrackInAudioEngineWithAutoplay:autoplay];
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            }
        }
    }];
}

- (void)advanceToNextTrackAutomatically:(BOOL)automatic {
    [self performStateMutation:^{
        SpotifyPlaybackQueueStepOutcome outcome =
            [self.queueState stepNextWithRepeatMode:self.repeatMode automatic:automatic];
        switch (outcome) {
            case SpotifyPlaybackQueueStepOutcomeNone:
                return;
            case SpotifyPlaybackQueueStepOutcomeRestartCurrent: {
                BOOL autoplay = automatic ? YES : self.isPlaying;
                self.currentTime = 0.0;
                self.playing = autoplay;
                if (autoplay && self.audioEngineStopped) {
                    [self loadCurrentTrackInAudioEngineWithAutoplay:YES];
                } else {
                    [self.audioEngine seekToTime:0.0];
                    if (autoplay) {
                        [self.audioEngine play];
                    }
                }
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            }
            case SpotifyPlaybackQueueStepOutcomeEndedAtBoundary:
                self.currentTime = self.duration;
                self.playing = NO;
                [self.audioEngine pause];
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            case SpotifyPlaybackQueueStepOutcomeMovedToTrack: {
                BOOL autoplay = automatic ? YES : self.isPlaying;
                self.currentTime = 0.0;
                self.consecutiveURLFailureCount = 0;
                self.playing = autoplay;
                [self recordListeningHistoryForTrack:self.currentTrack];
                [self loadCurrentTrackInAudioEngineWithAutoplay:autoplay];
                [self notifyStateChanged];
                [self notifyProgressChanged];
                return;
            }
        }
    }];
}

- (void)setShuffleEnabled:(BOOL)shuffleEnabled {
    [self performStateMutation:^{
        if (![self.queueState updateShuffleEnabled:shuffleEnabled]) {
            return;
        }
        [self.defaults setBool:self.queueState.isShuffleEnabled
                        forKey:SpotifyShuffleDefaultsKey];
        [self notifyStateChanged];
    }];
}

- (void)toggleShuffle {
    [self setShuffleEnabled:!self.isShuffleEnabled];
}

- (void)cycleRepeatMode {
    [self performStateMutation:^{
        switch (self.repeatMode) {
            case SpotifyPlaybackRepeatModeOff:
                self.repeatMode = SpotifyPlaybackRepeatModeAll;
                break;
            case SpotifyPlaybackRepeatModeAll:
                self.repeatMode = SpotifyPlaybackRepeatModeOne;
                break;
            default:
                self.repeatMode = SpotifyPlaybackRepeatModeOff;
                break;
        }
        [self.defaults setInteger:self.repeatMode forKey:SpotifyRepeatDefaultsKey];
        [self notifyStateChanged];
    }];
}

#pragma mark - Likes

- (BOOL)isTrackLiked:(SpotifyTrack *)track {
    return [self.likedTrackStore containsTrack:track];
}

- (BOOL)isCurrentTrackLiked {
    return [self isTrackLiked:self.currentTrack];
}

- (BOOL)toggleTrackLike:(SpotifyTrack *)track {
    if (!track) {
        return NO;
    }
    BOOL liked = [self.likedTrackStore toggleTrack:track];
    [self notifyLibraryChanged];
    return liked;
}

- (BOOL)unlikeTrack:(SpotifyTrack *)track {
    if (!track) {
        return NO;
    }
    BOOL removed = [self.likedTrackStore unlikeTrack:track];
    if (removed) {
        [self notifyLibraryChanged];
    }
    return removed;
}

- (void)clearLikedTracks {
    if ([self.likedTrackStore clearAllTracks]) {
        [self notifyLibraryChanged];
    }
}

- (NSArray<SpotifyTrack *> *)likedTracksSortedAscending:(BOOL)ascending {
    return [self.likedTrackStore tracksSortedByLikedDateAscending:ascending];
}

- (void)applyRemoteLikedTracks:(NSArray<SpotifyTrack *> *)tracks {
    [self.likedTrackStore replaceWithAuthoritativeTracks:tracks ?: @[]];
    self.likedTracksSource = SpotifyLikedTracksSourceCloud;
    [self notifyLibraryChanged];
}

- (void)resetLikedTracksSourceToLocal {
    if (self.likedTracksSource == SpotifyLikedTracksSourceLocal) {
        return;
    }
    self.likedTracksSource = SpotifyLikedTracksSourceLocal;
    [self notifyLibraryChanged];
}

- (BOOL)toggleCurrentTrackLike {
    return [self toggleTrackLike:self.currentTrack];
}

#pragma mark - Listening History

- (void)recordListeningHistoryForTrack:(SpotifyTrack *)track {
    if (!track) {
        return;
    }
    NSString *key = [self keyForTrack:track];
    if ([key isEqualToString:self.lastRecordedTrackKey ?: @""]) {
        return;
    }
    self.lastRecordedTrackKey = key;

    [self.recentTrackStore recordTrack:track];
    [self notifyLibraryChanged];
}

- (NSString *)keyForTrack:(SpotifyTrack *)track {
    if (!track) {
        return @"";
    }
    if (track.remoteType != SpotifyTrackRemoteTypeNone && track.remoteID != 0) {
        return [NSString stringWithFormat:@"%ld|%lld",
                (long)track.remoteType, track.remoteID];
    }
    return [NSString stringWithFormat:@"%@|%@|%ld",
            track.title,
            track.artist,
            (long)track.durationSeconds];
}

#pragma mark - Failure Handling

- (void)handleURLFailure:(NSError *)error {
    if ([error.domain isEqualToString:NSURLErrorDomain] &&
        error.code == NSURLErrorCancelled) {
        return;
    }

    [self performStateMutation:^{
        self.playing = NO;
        self.currentTime = 0.0;
        self.consecutiveURLFailureCount++;
        [self notifyPlaybackError:error];

        BOOL underRetryBudget =
            self.queueState.count > 1 &&
            self.consecutiveURLFailureCount < self.queueState.count;
        SpotifyPlaybackQueueStepOutcome outcome = underRetryBudget
            ? [self.queueState stepNextWithRepeatMode:self.repeatMode automatic:NO]
            : SpotifyPlaybackQueueStepOutcomeNone;

        if (outcome != SpotifyPlaybackQueueStepOutcomeMovedToTrack) {
            self.consecutiveURLFailureCount = 0;
            [self stopAudioEngine];
            [self notifyStateChanged];
            [self notifyProgressChanged];
            return;
        }

        self.currentTime = 0.0;
        self.playing = YES;
        [self recordListeningHistoryForTrack:self.currentTrack];
        [self loadCurrentTrackInAudioEngineWithAutoplay:YES];
        [self notifyStateChanged];
        [self notifyProgressChanged];
    }];
}

- (void)handlePlaybackFailure:(NSError *)error {
    (void)error;
    [self performStateMutation:^{
        self.playing = NO;
        self.currentTime = 0.0;
        self.consecutiveURLFailureCount = 0;
        [self stopAudioEngine];
        [self notifyStateChanged];
        [self notifyProgressChanged];
        [self notifyPlaybackError:[NSError
            errorWithDomain:SpotifyPlaybackManagerErrorDomain
                       code:1
                   userInfo:@{NSLocalizedDescriptionKey : SpotifyPlaybackCopyPlaybackFailed}]];
    }];
}

- (void)loadCurrentTrackInAudioEngineWithAutoplay:(BOOL)autoplay {
    self.audioEngineStopped = NO;
    [self.audioEngine loadTrack:self.currentTrack autoplay:autoplay];
}

- (void)stopAudioEngine {
    self.audioEngineStopped = YES;
    [self.audioEngine stop];
}

#pragma mark - Notification Dispatch

- (void)performStateMutation:(dispatch_block_t)mutations {
    self.stateMutationDepth++;
    if (mutations) {
        mutations();
    }
    self.stateMutationDepth--;
    if (self.stateMutationDepth == 0) {
        BOOL shouldNotifyState = self.pendingStateNotification;
        BOOL shouldNotifyProgress = self.pendingProgressNotification;
        self.pendingStateNotification = NO;
        self.pendingProgressNotification = NO;
        if (shouldNotifyState) {
            [[NSNotificationCenter defaultCenter]
                postNotificationName:SpotifyPlaybackStateDidChangeNotification
                              object:self];
        }
        if (shouldNotifyProgress) {
            [[NSNotificationCenter defaultCenter]
                postNotificationName:SpotifyPlaybackProgressDidChangeNotification
                              object:self];
        }
    }
}

- (void)notifyPlaybackError:(NSError *)error {
    NSString *message = error.localizedDescription;
    if (message.length == 0) {
        message = SpotifyPlaybackCopyPlaybackFailed;
    }
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyPlaybackErrorDidOccurNotification
                      object:self
                    userInfo:@{NSLocalizedDescriptionKey : message}];
}

- (void)notifyStateChanged {
    if (self.stateMutationDepth > 0) {
        self.pendingStateNotification = YES;
        return;
    }
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyPlaybackStateDidChangeNotification
                      object:self];
}

- (void)notifyProgressChanged {
    if (self.stateMutationDepth > 0) {
        self.pendingProgressNotification = YES;
        return;
    }
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyPlaybackProgressDidChangeNotification
                      object:self];
}

- (void)notifyLibraryChanged {
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyPlaybackLibraryDidChangeNotification
                      object:self];
}

@end
