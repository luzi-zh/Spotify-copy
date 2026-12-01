//
//  SpotifyAudioSessionService.m
//  Spotify
//

#import "SpotifyAudioSessionService.h"
#import <AVFoundation/AVFoundation.h>
#import "SpotifyPlaybackCopy.h"
#import "SpotifyPlaybackManager.h"

@interface SpotifyAudioSessionService ()

@property (nonatomic, weak) SpotifyPlaybackManager *playbackManager;
@property (nonatomic, assign) BOOL started;
@property (nonatomic, assign) BOOL sessionConfigured;
@property (nonatomic, assign) BOOL sessionActive;
@property (nonatomic, assign) BOOL interruptionActive;
@property (nonatomic, assign) BOOL wasPlayingBeforeInterruption;
@property (nonatomic, assign) NSUInteger deactivationSerial;

@end

@implementation SpotifyAudioSessionService

- (instancetype)initWithPlaybackManager:(SpotifyPlaybackManager *)playbackManager {
    self = [super init];
    if (self) {
        _playbackManager = playbackManager;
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

    NSError *error = nil;
    self.sessionConfigured =
        [[AVAudioSession sharedInstance]
            setCategory:AVAudioSessionCategoryPlayback
                  mode:AVAudioSessionModeDefault
               options:0
                 error:&error];
    if (!self.sessionConfigured) {
        [self notifyAudioSessionFailure:error];
    }

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(playbackStateChanged:)
                   name:SpotifyPlaybackStateDidChangeNotification
                 object:self.playbackManager];
    [center addObserver:self
               selector:@selector(handleInterruptionNotification:)
                   name:AVAudioSessionInterruptionNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(handleRouteChangeNotification:)
                   name:AVAudioSessionRouteChangeNotification
                 object:nil];

    if (self.playbackManager.isPlaying) {
        [self activateSessionIfNeeded];
    }
}

- (void)stop {
    if (!self.started) {
        return;
    }
    self.started = NO;
    self.deactivationSerial++;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self deactivateSessionIfNeeded];
}

- (void)playbackStateChanged:(NSNotification *)notification {
    (void)notification;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self playbackStateChanged:notification];
        });
        return;
    }
    if (!self.started) {
        return;
    }
    if (self.playbackManager.isPlaying) {
        self.deactivationSerial++;
        [self activateSessionIfNeeded];
    } else if (!self.interruptionActive) {
        if (self.playbackManager.currentTrack == nil) {
            self.deactivationSerial++;
            [self deactivateSessionIfNeeded];
            return;
        }
        NSUInteger serial = ++self.deactivationSerial;
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || !self.started || serial != self.deactivationSerial ||
                self.playbackManager.isPlaying || self.interruptionActive) {
                return;
            }
            [self deactivateSessionIfNeeded];
        });
    }
}

- (void)handleInterruptionNotification:(NSNotification *)notification {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self handleInterruptionNotification:notification];
        });
        return;
    }

    NSNumber *typeNumber = notification.userInfo[AVAudioSessionInterruptionTypeKey];
    AVAudioSessionInterruptionType type =
        (AVAudioSessionInterruptionType)typeNumber.unsignedIntegerValue;
    if (type == AVAudioSessionInterruptionTypeBegan) {
        if (self.interruptionActive) {
            return;
        }
        self.interruptionActive = YES;
        self.sessionActive = NO;
        self.wasPlayingBeforeInterruption = self.playbackManager.isPlaying;
        [self.playbackManager pause];
        return;
    }
    if (type != AVAudioSessionInterruptionTypeEnded) {
        return;
    }

    NSNumber *optionNumber = notification.userInfo[AVAudioSessionInterruptionOptionKey];
    BOOL shouldResume =
        (optionNumber.unsignedIntegerValue & AVAudioSessionInterruptionOptionShouldResume) != 0;
    BOOL shouldRestorePlayback = self.wasPlayingBeforeInterruption && shouldResume;
    self.interruptionActive = NO;
    self.wasPlayingBeforeInterruption = NO;
    if (shouldRestorePlayback) {
        self.deactivationSerial++;
        [self.playbackManager play];
    } else {
        self.deactivationSerial++;
        [self deactivateSessionIfNeeded];
    }
}

- (void)handleRouteChangeNotification:(NSNotification *)notification {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self handleRouteChangeNotification:notification];
        });
        return;
    }

    NSNumber *reasonNumber = notification.userInfo[AVAudioSessionRouteChangeReasonKey];
    AVAudioSessionRouteChangeReason reason =
        (AVAudioSessionRouteChangeReason)reasonNumber.unsignedIntegerValue;
    if (reason != AVAudioSessionRouteChangeReasonOldDeviceUnavailable) {
        return;
    }
    self.wasPlayingBeforeInterruption = NO;
    [self.playbackManager pause];
}

- (void)activateSessionIfNeeded {
    if (!self.sessionConfigured || self.sessionActive) {
        return;
    }
    NSError *error = nil;
    BOOL activated = [[AVAudioSession sharedInstance] setActive:YES error:&error];
    self.sessionActive = activated;
    if (!activated) {
        [self notifyAudioSessionFailure:error];
    }
}

- (void)deactivateSessionIfNeeded {
    if (!self.sessionConfigured || !self.sessionActive) {
        return;
    }
    NSError *error = nil;
    [[AVAudioSession sharedInstance]
        setActive:NO
        withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation
              error:&error];
    self.sessionActive = NO;
}

- (void)notifyAudioSessionFailure:(nullable NSError *)error {
    (void)error;
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyPlaybackErrorDidOccurNotification
                      object:self.playbackManager
                    userInfo:@{
                        NSLocalizedDescriptionKey :
                            SpotifyPlaybackCopyAudioSessionUnavailable
                    }];
}

@end
