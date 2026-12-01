//
//  SpotifyAudioSessionServiceTests.m
//  SpotifyTests
//

#import <AVFoundation/AVFoundation.h>
#import <XCTest/XCTest.h>
#import "SpotifyAudioSessionService.h"
#import "SpotifyMockAudioEngine.h"
#import "SpotifyPlaybackManager.h"

@interface SpotifyAudioSessionService (SpotifyTesting)

- (void)handleInterruptionNotification:(NSNotification *)notification;
- (void)handleRouteChangeNotification:(NSNotification *)notification;

@end

@interface SpotifyPlaybackManager (SpotifyAudioSessionTesting)

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                         userDefaults:(NSUserDefaults *)userDefaults;

@end

@interface SpotifyAudioSessionServiceTests : XCTestCase

@property (nonatomic, strong) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) SpotifyMockAudioEngine *audioEngine;
@property (nonatomic, strong) SpotifyPlaybackManager *manager;
@property (nonatomic, strong) SpotifyAudioSessionService *service;

@end

@implementation SpotifyAudioSessionServiceTests

- (void)setUp {
    [super setUp];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyAudioSessionTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.audioEngine = [[SpotifyMockAudioEngine alloc] init];
    self.manager =
        [[SpotifyPlaybackManager alloc] initWithAudioEngine:self.audioEngine
                                               userDefaults:self.defaults];
    self.service = [[SpotifyAudioSessionService alloc] initWithPlaybackManager:self.manager];
}

- (void)tearDown {
    self.service = nil;
    self.manager = nil;
    self.audioEngine = nil;
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

- (void)loadPlayingTrack {
    SpotifyTrack *track = [[SpotifyTrack alloc]
        initWithTitle:@"音频会话测试"
               artist:@"SpotifyTests"
         artworkTitle:@"测试"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:180
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:2001
        remoteSongID:2001
            itemCount:0];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    XCTAssertTrue(self.manager.isPlaying);
}

- (NSNotification *)interruptionNotificationWithType:(AVAudioSessionInterruptionType)type
                                              options:
                                                  (AVAudioSessionInterruptionOptions)options {
    return [NSNotification
        notificationWithName:AVAudioSessionInterruptionNotification
                      object:AVAudioSession.sharedInstance
                    userInfo:@{
                        AVAudioSessionInterruptionTypeKey : @(type),
                        AVAudioSessionInterruptionOptionKey : @(options)
                    }];
}

- (void)test_interruptionBeganAndShouldResume_restoresPlayback {
    [self loadPlayingTrack];

    [self.service handleInterruptionNotification:
        [self interruptionNotificationWithType:AVAudioSessionInterruptionTypeBegan
                                       options:0]];
    XCTAssertFalse(self.manager.isPlaying);

    [self.service handleInterruptionNotification:
        [self interruptionNotificationWithType:AVAudioSessionInterruptionTypeEnded
                                       options:AVAudioSessionInterruptionOptionShouldResume]];
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_interruptionEndedWithoutResume_keepsPlaybackPaused {
    [self loadPlayingTrack];
    [self.service handleInterruptionNotification:
        [self interruptionNotificationWithType:AVAudioSessionInterruptionTypeBegan
                                       options:0]];

    [self.service handleInterruptionNotification:
        [self interruptionNotificationWithType:AVAudioSessionInterruptionTypeEnded
                                       options:0]];

    XCTAssertFalse(self.manager.isPlaying);
}

- (void)test_oldDeviceUnavailable_pausesWithoutResuming {
    [self loadPlayingTrack];
    NSNotification *notification = [NSNotification
        notificationWithName:AVAudioSessionRouteChangeNotification
                      object:AVAudioSession.sharedInstance
                    userInfo:@{
                        AVAudioSessionRouteChangeReasonKey :
                            @(AVAudioSessionRouteChangeReasonOldDeviceUnavailable)
                    }];

    [self.service handleRouteChangeNotification:notification];

    XCTAssertFalse(self.manager.isPlaying);
    XCTAssertEqual(self.audioEngine.pauseCount, 1);
}

- (void)test_newDeviceAvailable_keepsPlaybackPlaying {
    [self loadPlayingTrack];
    NSNotification *notification = [NSNotification
        notificationWithName:AVAudioSessionRouteChangeNotification
                      object:AVAudioSession.sharedInstance
                    userInfo:@{
                        AVAudioSessionRouteChangeReasonKey :
                            @(AVAudioSessionRouteChangeReasonNewDeviceAvailable)
                    }];

    [self.service handleRouteChangeNotification:notification];

    XCTAssertTrue(self.manager.isPlaying);
    XCTAssertEqual(self.audioEngine.pauseCount, 0);
}

@end
