//
//  SpotifyNowPlayingService.m
//  Spotify
//

#import "SpotifyNowPlayingService.h"
#import <MediaPlayer/MediaPlayer.h>
#import "SpotifyImageLoader.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyTrack.h"

@interface SpotifyNowPlayingService ()

@property (nonatomic, weak) SpotifyPlaybackManager *playbackManager;
@property (nonatomic, assign) BOOL started;
@property (nonatomic, strong) NSCache<NSString *, MPMediaItemArtwork *> *artworkCache;
@property (nonatomic, strong) NSMutableSet<NSString *> *failedArtworkURLStrings;
@property (nonatomic, copy, nullable) NSString *loadingArtworkURLString;
@property (nonatomic, assign) NSUInteger artworkRequestSerial;
@property (nonatomic, strong, nullable) id playCommandTarget;
@property (nonatomic, strong, nullable) id pauseCommandTarget;
@property (nonatomic, strong, nullable) id toggleCommandTarget;
@property (nonatomic, strong, nullable) id nextCommandTarget;
@property (nonatomic, strong, nullable) id previousCommandTarget;
@property (nonatomic, strong, nullable) id changePositionCommandTarget;

@end

@implementation SpotifyNowPlayingService

- (instancetype)initWithPlaybackManager:(SpotifyPlaybackManager *)playbackManager {
    self = [super init];
    if (self) {
        _playbackManager = playbackManager;
        _artworkCache = [[NSCache alloc] init];
        _artworkCache.countLimit = 24;
        _failedArtworkURLStrings = [NSMutableSet set];
    }
    return self;
}

- (void)dealloc {
    [self stop];
}

- (void)start {
    if (self.started) {
        return;
    }
    self.started = YES;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(playbackStateChanged:)
                   name:SpotifyPlaybackStateDidChangeNotification
                 object:self.playbackManager];
    [center addObserver:self
               selector:@selector(playbackProgressChanged:)
                   name:SpotifyPlaybackProgressDidChangeNotification
                 object:self.playbackManager];
    [self bindRemoteCommands];
    [self updateNowPlayingInfo];
}

- (void)stop {
    if (!self.started) {
        return;
    }
    self.started = NO;
    self.artworkRequestSerial++;
    self.loadingArtworkURLString = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self removeRemoteCommands];
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = nil;
}

- (void)playbackStateChanged:(NSNotification *)notification {
    [self updateNowPlayingInfo];
}

- (void)playbackProgressChanged:(NSNotification *)notification {
    [self updateNowPlayingInfo];
}

- (void)bindRemoteCommands {
    MPRemoteCommandCenter *center = MPRemoteCommandCenter.sharedCommandCenter;
    __weak typeof(self) weakSelf = self;

    self.playCommandTarget =
        [center.playCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(
            MPRemoteCommandEvent *event) {
        (void)event;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager play];
        }];
    }];
    self.pauseCommandTarget =
        [center.pauseCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(
            MPRemoteCommandEvent *event) {
        (void)event;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager pause];
        }];
    }];
    self.toggleCommandTarget =
        [center.togglePlayPauseCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(
            MPRemoteCommandEvent *event) {
        (void)event;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager togglePlayback];
        }];
    }];
    self.nextCommandTarget =
        [center.nextTrackCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(
            MPRemoteCommandEvent *event) {
        (void)event;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager playNext];
        }];
    }];
    self.previousCommandTarget =
        [center.previousTrackCommand addTargetWithHandler:^MPRemoteCommandHandlerStatus(
            MPRemoteCommandEvent *event) {
        (void)event;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager playPrevious];
        }];
    }];
    self.changePositionCommandTarget =
        [center.changePlaybackPositionCommand
            addTargetWithHandler:^MPRemoteCommandHandlerStatus(MPRemoteCommandEvent *event) {
        if (![event isKindOfClass:[MPChangePlaybackPositionCommandEvent class]]) {
            return MPRemoteCommandHandlerStatusCommandFailed;
        }
        MPChangePlaybackPositionCommandEvent *positionEvent =
            (MPChangePlaybackPositionCommandEvent *)event;
        NSTimeInterval position = positionEvent.positionTime;
        return [weakSelf performPlaybackCommand:^{
            [weakSelf.playbackManager seekToTime:position];
        }];
    }];
}

- (void)removeRemoteCommands {
    MPRemoteCommandCenter *center = MPRemoteCommandCenter.sharedCommandCenter;
    if (self.playCommandTarget != nil) {
        [center.playCommand removeTarget:self.playCommandTarget];
    }
    if (self.pauseCommandTarget != nil) {
        [center.pauseCommand removeTarget:self.pauseCommandTarget];
    }
    if (self.toggleCommandTarget != nil) {
        [center.togglePlayPauseCommand removeTarget:self.toggleCommandTarget];
    }
    if (self.nextCommandTarget != nil) {
        [center.nextTrackCommand removeTarget:self.nextCommandTarget];
    }
    if (self.previousCommandTarget != nil) {
        [center.previousTrackCommand removeTarget:self.previousCommandTarget];
    }
    if (self.changePositionCommandTarget != nil) {
        [center.changePlaybackPositionCommand removeTarget:self.changePositionCommandTarget];
    }
    self.playCommandTarget = nil;
    self.pauseCommandTarget = nil;
    self.toggleCommandTarget = nil;
    self.nextCommandTarget = nil;
    self.previousCommandTarget = nil;
    self.changePositionCommandTarget = nil;
}

- (MPRemoteCommandHandlerStatus)performPlaybackCommand:(dispatch_block_t)command {
    SpotifyPlaybackManager *manager = self.playbackManager;
    if (manager.currentTrack == nil) {
        return MPRemoteCommandHandlerStatusNoSuchContent;
    }
    if ([NSThread isMainThread]) {
        command();
    } else {
        dispatch_async(dispatch_get_main_queue(), command);
    }
    return MPRemoteCommandHandlerStatusSuccess;
}

- (void)updateNowPlayingInfo {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self updateNowPlayingInfo];
        });
        return;
    }

    SpotifyPlaybackManager *manager = self.playbackManager;
    SpotifyTrack *track = manager.currentTrack;
    [self updateRemoteCommandAvailabilityForManager:manager];
    if (track == nil) {
        self.artworkRequestSerial++;
        self.loadingArtworkURLString = nil;
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = nil;
        return;
    }

    NSTimeInterval duration = MAX(1.0, manager.duration);
    NSTimeInterval elapsed = MIN(MAX(0.0, manager.currentTime), duration);
    NSMutableDictionary<NSString *, id> *info = [NSMutableDictionary dictionary];
    info[MPMediaItemPropertyTitle] = track.title;
    info[MPMediaItemPropertyArtist] = track.artist;
    info[MPMediaItemPropertyAlbumTitle] = track.artworkTitle;
    info[MPMediaItemPropertyPlaybackDuration] = @(duration);
    info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @(elapsed);
    info[MPNowPlayingInfoPropertyPlaybackRate] = @(manager.isPlaying ? 1.0 : 0.0);
    info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = @1.0;
    info[MPNowPlayingInfoPropertyMediaType] = @(MPNowPlayingInfoMediaTypeAudio);
    info[MPNowPlayingInfoPropertyPlaybackQueueCount] = @(manager.queue.count);
    info[MPNowPlayingInfoPropertyPlaybackQueueIndex] = @(manager.currentIndex);

    NSString *artworkURLString = track.artworkURLString;
    MPMediaItemArtwork *artwork = artworkURLString.length > 0
        ? [self.artworkCache objectForKey:artworkURLString]
        : nil;
    if (artwork != nil) {
        info[MPMediaItemPropertyArtwork] = artwork;
    }
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = info;
    [self loadArtworkForURLString:artworkURLString];
}

- (void)updateRemoteCommandAvailabilityForManager:(SpotifyPlaybackManager *)manager {
    MPRemoteCommandCenter *center = MPRemoteCommandCenter.sharedCommandCenter;
    BOOL hasTrack = manager.currentTrack != nil;
    center.playCommand.enabled = hasTrack && !manager.isPlaying;
    center.pauseCommand.enabled = hasTrack && manager.isPlaying;
    center.togglePlayPauseCommand.enabled = hasTrack;
    center.nextTrackCommand.enabled = hasTrack && manager.queue.count > 1;
    center.previousTrackCommand.enabled = hasTrack && manager.queue.count > 1;
    center.changePlaybackPositionCommand.enabled = hasTrack;
}

- (void)loadArtworkForURLString:(nullable NSString *)URLString {
    if (URLString.length == 0) {
        self.loadingArtworkURLString = nil;
        self.artworkRequestSerial++;
        return;
    }
    if ([self.artworkCache objectForKey:URLString] != nil ||
        [self.failedArtworkURLStrings containsObject:URLString] ||
        [self.loadingArtworkURLString isEqualToString:URLString]) {
        return;
    }

    self.loadingArtworkURLString = URLString;
    NSUInteger requestSerial = ++self.artworkRequestSerial;
    __weak typeof(self) weakSelf = self;
    [[SpotifyImageLoader sharedLoader]
        loadImageForURLString:URLString
                   completion:^(UIImage *image) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || requestSerial != self.artworkRequestSerial) {
            return;
        }
        self.loadingArtworkURLString = nil;
        if (image == nil) {
            [self.failedArtworkURLStrings addObject:URLString];
            return;
        }
        if (![self.playbackManager.currentTrack.artworkURLString isEqualToString:URLString]) {
            return;
        }
        MPMediaItemArtwork *artwork = [[MPMediaItemArtwork alloc]
            initWithBoundsSize:image.size
               requestHandler:^UIImage *(CGSize size) {
            (void)size;
            return image;
        }];
        [self.artworkCache setObject:artwork forKey:URLString];
        [self updateNowPlayingInfo];
    }];
}

@end
