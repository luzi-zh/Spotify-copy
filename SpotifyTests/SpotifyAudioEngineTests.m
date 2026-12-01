//
//  SpotifyAudioEngineTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyAudioEngine.h"
#import "SpotifySongURLService.h"

@interface SpotifyStubSongURLService : SpotifySongURLService

@property (nonatomic, strong) NSURL *audioURL;
@property (nonatomic, assign) NSTimeInterval delay;
@property (nonatomic, assign) NSInteger fetchCount;
@property (nonatomic, assign) BOOL didCancel;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifyStubSongURLService

- (void)fetchPlaybackURLForTrack:(SpotifyTrack *)track
                      completion:(SpotifySongURLServiceCompletion)completion {
    (void)track;
    self.fetchCount++;
    if (self.delay <= 0.0) {
        completion(self.audioURL, nil);
        return;
    }
    NSUInteger serial = ++self.requestSerial;
    NSURL *audioURL = self.audioURL;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(self.delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        completion(audioURL, nil);
    });
}

- (void)cancel {
    self.requestSerial++;
    self.didCancel = YES;
}

@end

@interface SpotifyAudioEngine (SpotifyTesting)

- (instancetype)initWithSongURLService:(SpotifySongURLService *)songURLService;

@end

@interface SpotifyAudioEngineTests : XCTestCase

@property (nonatomic, strong) SpotifyStubSongURLService *URLService;
@property (nonatomic, strong) SpotifyAudioEngine *audioEngine;

@end

@implementation SpotifyAudioEngineTests

- (void)setUp {
    [super setUp];
    NSURL *fixtureURL =
        [[NSBundle bundleForClass:self.class] URLForResource:@"playback-test"
                                               withExtension:@"wav"];
    XCTAssertNotNil(fixtureURL, @"缺少 playback-test.wav 测试音频");
    self.URLService = [[SpotifyStubSongURLService alloc] init];
    self.URLService.audioURL = fixtureURL;
    self.audioEngine =
        [[SpotifyAudioEngine alloc] initWithSongURLService:self.URLService];
}

- (void)tearDown {
    [self.audioEngine stop];
    self.audioEngine = nil;
    self.URLService = nil;
    [super tearDown];
}

- (SpotifyTrack *)testTrack {
    return [[SpotifyTrack alloc]
        initWithTitle:@"测试音频"
               artist:@"SpotifyTests"
         artworkTitle:@"测试"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:4
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:1001
        remoteSongID:1001
            itemCount:0];
}

- (void)test_audioEngine_loadTrackAutoplayFalse_doesNotResolveURL {
    [self.audioEngine loadTrack:[self testTrack] autoplay:NO];

    XCTAssertEqual(self.URLService.fetchCount, 0);
    XCTAssertFalse(self.audioEngine.isPlaying);
}

- (void)test_audioEngine_repeatedSameTrack_resolvesURLOnce {
    SpotifyTrack *track = [self testTrack];

    [self.audioEngine loadTrack:track autoplay:YES];
    [self.audioEngine loadTrack:track autoplay:YES];

    XCTAssertEqual(self.URLService.fetchCount, 1);
}

- (void)test_audioEngine_playPauseSeek_tracksRealPlayerTime {
    SpotifyTrack *track = [self testTrack];
    XCTestExpectation *progressExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"播放进度前进"];
    __block BOOL didFulfillProgress = NO;
    self.audioEngine.progressHandler =
        ^(NSTimeInterval currentTime, NSTimeInterval duration) {
        (void)duration;
        if (currentTime > 0.1 && !didFulfillProgress) {
            didFulfillProgress = YES;
            [progressExpectation fulfill];
        }
    };

    [self.audioEngine loadTrack:track autoplay:YES];
    [self waitForExpectations:@[progressExpectation] timeout:5.0];
    XCTAssertTrue(self.audioEngine.isPlaying);

    [self.audioEngine pause];
    NSTimeInterval pausedTime = self.audioEngine.currentTime;
    XCTestExpectation *pauseExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"暂停后等待"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.7 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        XCTAssertLessThan(fabs(self.audioEngine.currentTime - pausedTime), 0.15);
        [pauseExpectation fulfill];
    });
    [self waitForExpectations:@[pauseExpectation] timeout:2.0];
    XCTAssertFalse(self.audioEngine.isPlaying);

    XCTestExpectation *seekExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"seek 生效"];
    __block BOOL didFulfillSeek = NO;
    self.audioEngine.progressHandler =
        ^(NSTimeInterval currentTime, NSTimeInterval duration) {
        (void)duration;
        if (fabs(currentTime - 1.5) < 0.15 && !didFulfillSeek) {
            didFulfillSeek = YES;
            [seekExpectation fulfill];
        }
    };
    [self.audioEngine seekToTime:1.5];
    [self waitForExpectations:@[seekExpectation] timeout:3.0];
    XCTAssertEqualWithAccuracy(self.audioEngine.currentTime, 1.5, 0.15);
}

- (void)test_audioEngine_switchTrackAsyncURL_staysPlayingAndAdvancesProgress {
    SpotifyTrack *firstTrack = [self testTrack];
    SpotifyTrack *secondTrack = [[SpotifyTrack alloc]
        initWithTitle:@"测试音频 2"
               artist:@"SpotifyTests"
         artworkTitle:@"测试 2"
    artworkURLString:nil
          paletteIndex:1
       durationSeconds:4
            remoteType:SpotifyTrackRemoteTypeSong
              remoteID:1002
         remoteSongID:1002
             itemCount:0];

    XCTestExpectation *firstProgressExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"第一首播放进度前进"];
    __block BOOL didFulfillFirst = NO;
    self.audioEngine.progressHandler =
        ^(NSTimeInterval currentTime, NSTimeInterval duration) {
        (void)duration;
        if (currentTime > 0.1 && !didFulfillFirst) {
            didFulfillFirst = YES;
            [firstProgressExpectation fulfill];
        }
    };

    [self.audioEngine loadTrack:firstTrack autoplay:YES];
    [self waitForExpectations:@[firstProgressExpectation] timeout:5.0];
    XCTAssertTrue(self.audioEngine.isPlaying);

    NSMutableArray<NSNumber *> *stateEvents = [NSMutableArray array];
    self.audioEngine.stateHandler = ^(BOOL isPlaying) {
        [stateEvents addObject:@(isPlaying)];
    };

    XCTestExpectation *secondProgressExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"切歌后第二首播放进度前进"];
    __block BOOL didFulfillSecond = NO;
    self.audioEngine.progressHandler =
        ^(NSTimeInterval currentTime, NSTimeInterval duration) {
        (void)duration;
        if (currentTime > 0.1 && !didFulfillSecond) {
            didFulfillSecond = YES;
            [secondProgressExpectation fulfill];
        }
    };

    self.URLService.delay = 0.05;
    [self.audioEngine loadTrack:secondTrack autoplay:YES];
    XCTAssertTrue(self.audioEngine.isPlaying);

    [self waitForExpectations:@[secondProgressExpectation] timeout:5.0];
    XCTAssertTrue(self.audioEngine.isPlaying);
    XCTAssertFalse([stateEvents containsObject:@NO]);
}

@end
