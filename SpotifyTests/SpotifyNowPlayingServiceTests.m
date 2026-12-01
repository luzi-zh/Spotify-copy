//
//  SpotifyNowPlayingServiceTests.m
//  SpotifyTests
//

#import <MediaPlayer/MediaPlayer.h>
#import <XCTest/XCTest.h>
#import "SpotifyMockAudioEngine.h"
#import "SpotifyNowPlayingService.h"
#import "SpotifyPlaybackManager.h"

@interface SpotifyNowPlayingService (SpotifyTesting)

- (void)updateNowPlayingInfo;

@end

@interface SpotifyPlaybackManager (SpotifyNowPlayingTesting)

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                         userDefaults:(NSUserDefaults *)userDefaults;

@end

@interface SpotifyNowPlayingServiceTests : XCTestCase

@property (nonatomic, strong) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) SpotifyMockAudioEngine *audioEngine;
@property (nonatomic, strong) SpotifyPlaybackManager *manager;
@property (nonatomic, strong) SpotifyNowPlayingService *service;

@end

@implementation SpotifyNowPlayingServiceTests

- (void)setUp {
    [super setUp];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyNowPlayingTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.audioEngine = [[SpotifyMockAudioEngine alloc] init];
    self.manager =
        [[SpotifyPlaybackManager alloc] initWithAudioEngine:self.audioEngine
                                               userDefaults:self.defaults];
    self.service = [[SpotifyNowPlayingService alloc] initWithPlaybackManager:self.manager];
}

- (void)tearDown {
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = nil;
    self.service = nil;
    self.manager = nil;
    self.audioEngine = nil;
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

- (SpotifyTrack *)track {
    return [[SpotifyTrack alloc]
        initWithTitle:@"Now Playing 测试"
               artist:@"SpotifyTests"
         artworkTitle:@"测试专辑"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:240
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:3001
        remoteSongID:3001
            itemCount:0];
}

- (void)test_updateNowPlayingInfo_playingTrack_populatesMetadataAndRate {
    [self.manager loadQueue:@[self.track] startIndex:0 autoplay:YES];
    [self.audioEngine simulateProgress:32.5 duration:240.0];

    [self.service updateNowPlayingInfo];

    NSDictionary<NSString *, id> *info =
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    XCTAssertEqualObjects(info[MPMediaItemPropertyTitle], @"Now Playing 测试");
    XCTAssertEqualObjects(info[MPMediaItemPropertyArtist], @"SpotifyTests");
    XCTAssertEqualWithAccuracy(
        [info[MPMediaItemPropertyPlaybackDuration] doubleValue], 240.0, 0.001);
    XCTAssertEqualWithAccuracy(
        [info[MPNowPlayingInfoPropertyElapsedPlaybackTime] doubleValue], 32.5, 0.001);
    XCTAssertEqualWithAccuracy(
        [info[MPNowPlayingInfoPropertyPlaybackRate] doubleValue], 1.0, 0.001);
}

- (void)test_updateNowPlayingInfo_pausedTrack_setsZeroPlaybackRate {
    [self.manager loadQueue:@[self.track] startIndex:0 autoplay:YES];
    [self.manager pause];

    [self.service updateNowPlayingInfo];

    NSDictionary<NSString *, id> *info =
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo;
    XCTAssertEqualWithAccuracy(
        [info[MPNowPlayingInfoPropertyPlaybackRate] doubleValue], 0.0, 0.001);
}

- (void)test_updateNowPlayingInfo_emptyQueue_clearsInfo {
    [self.manager loadQueue:@[self.track] startIndex:0 autoplay:YES];
    [self.service updateNowPlayingInfo];

    [self.manager loadQueue:@[] startIndex:0 autoplay:NO];
    [self.service updateNowPlayingInfo];

    XCTAssertNil(MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo);
}

@end
