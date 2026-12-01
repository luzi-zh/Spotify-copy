//
//  SpotifyPlaybackSystemCoordinator.m
//  Spotify
//

#import "SpotifyPlaybackSystemCoordinator.h"
#import <UIKit/UIKit.h>
#import "SpotifyAudioSessionService.h"
#import "SpotifyNowPlayingService.h"
#import "SpotifyPlaybackManager.h"

@interface SpotifyPlaybackSystemCoordinator ()

@property (nonatomic, assign) BOOL started;
@property (nonatomic, strong, nullable) SpotifyAudioSessionService *audioSessionService;
@property (nonatomic, strong, nullable) SpotifyNowPlayingService *nowPlayingService;

@end

@implementation SpotifyPlaybackSystemCoordinator

+ (instancetype)sharedCoordinator {
    static SpotifyPlaybackSystemCoordinator *coordinator;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        coordinator = [[self alloc] init];
    });
    return coordinator;
}

- (void)start {
    if (self.started) {
        return;
    }
    self.started = YES;

    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    self.audioSessionService =
        [[SpotifyAudioSessionService alloc] initWithPlaybackManager:manager];
    self.nowPlayingService =
        [[SpotifyNowPlayingService alloc] initWithPlaybackManager:manager];
    [self.audioSessionService start];
    [self.nowPlayingService start];

    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(applicationDidBecomeActive:)
               name:UIApplicationDidBecomeActiveNotification
             object:nil];
}

- (void)applicationDidBecomeActive:(NSNotification *)notification {
    [[SpotifyPlaybackManager sharedManager] synchronizePlaybackTime];
}

@end
