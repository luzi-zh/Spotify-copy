//
//  SpotifyPlaybackManagerTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyMockAudioEngine.h"
#import "SpotifyPlaybackCopy.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifySongURLService.h"

@interface SpotifyPlaybackManager (SpotifyTesting)

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                         userDefaults:(NSUserDefaults *)userDefaults;

@end

@interface SpotifyPlaybackManagerTests : XCTestCase

@property (nonatomic, strong) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) SpotifyMockAudioEngine *audioEngine;
@property (nonatomic, strong) SpotifyPlaybackManager *manager;

@end

@implementation SpotifyPlaybackManagerTests

- (void)setUp {
    [super setUp];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyPlaybackManagerTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.audioEngine = [[SpotifyMockAudioEngine alloc] init];
    self.manager =
        [[SpotifyPlaybackManager alloc] initWithAudioEngine:self.audioEngine
                                               userDefaults:self.defaults];
}

- (void)tearDown {
    self.manager = nil;
    self.audioEngine = nil;
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

- (SpotifyTrack *)remoteTrackWithIdentifier:(long long)identifier
                                   duration:(NSInteger)duration {
    return [[SpotifyTrack alloc]
        initWithTitle:[NSString stringWithFormat:@"歌曲 %lld", identifier]
               artist:@"测试艺人"
         artworkTitle:@"测试"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:duration
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:identifier
        remoteSongID:identifier
            itemCount:0];
}

- (void)setRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode {
    while (self.manager.repeatMode != repeatMode) {
        [self.manager cycleRepeatMode];
    }
}

- (void)test_loadQueue_startIndexAutoplayTrue_loadsSelectedTrack {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];

    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:1 autoplay:YES];

    XCTAssertEqualObjects(self.manager.currentTrack, secondTrack);
    XCTAssertEqual(self.manager.currentIndex, 1);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, secondTrack);
    XCTAssertTrue(self.audioEngine.lastAutoplay);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_loadQueue_emptyQueue_stopsEngineAndClearsState {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];

    [self.manager loadQueue:@[] startIndex:0 autoplay:NO];

    XCTAssertNil(self.manager.currentTrack);
    XCTAssertEqual(self.manager.queue.count, 0);
    XCTAssertEqual(self.audioEngine.stopCount, 1);
    XCTAssertFalse(self.manager.isPlaying);
    XCTAssertEqualWithAccuracy(self.manager.currentTime, 0.0, 0.001);
}

- (void)test_audioProgress_progressCallback_updatesCurrentTime {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];

    [self.audioEngine simulateProgress:12.5 duration:180.0];

    XCTAssertEqualWithAccuracy(self.manager.currentTime, 12.5, 0.001);
}

- (void)test_duration_engineDurationKnown_prefersEngineValue {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    self.audioEngine.duration = 321.0;

    XCTAssertEqualWithAccuracy(self.manager.duration, 321.0, 0.001);
}

- (void)test_duration_engineDurationUnknown_fallsBackToTrackMetadata {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:226];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    self.audioEngine.duration = NAN;

    XCTAssertEqualWithAccuracy(self.manager.duration, 226.0, 0.001);
}

- (void)test_synchronizePlaybackTime_engineTimeChanged_refreshesManagerTime {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:226];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    self.audioEngine.currentTime = 74.5;

    [self.manager synchronizePlaybackTime];

    XCTAssertEqual(self.audioEngine.synchronizeCount, 1);
    XCTAssertEqualWithAccuracy(self.manager.currentTime, 74.5, 0.001);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_playbackEnded_repeatOffAtLast_pausesWithoutWrapping {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];

    [self.audioEngine simulateEnd];

    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertFalse(self.manager.isPlaying);
    XCTAssertEqual(self.audioEngine.pauseCount, 1);
    XCTAssertEqualWithAccuracy(self.manager.currentTime, self.manager.duration, 0.001);
}

- (void)test_playbackEnded_repeatAllAtLast_wrapsToFirst {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:1 autoplay:YES];
    [self setRepeatMode:SpotifyPlaybackRepeatModeAll];

    [self.audioEngine simulateEnd];

    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqualObjects(self.manager.currentTrack, firstTrack);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, firstTrack);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_playbackEnded_repeatOne_seeksAndRestartsCurrentTrack {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    [self setRepeatMode:SpotifyPlaybackRepeatModeOne];
    NSInteger initialLoadCount = self.audioEngine.loadCount;

    [self.audioEngine simulateEnd];

    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqual(self.audioEngine.loadCount, initialLoadCount);
    XCTAssertEqualWithAccuracy(self.audioEngine.lastSeekTime, 0.0, 0.001);
    XCTAssertEqual(self.audioEngine.playCount, 1);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_playNext_middleTrack_loadsNextAutoplayTrack {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];

    [self.manager playNext];

    XCTAssertEqual(self.manager.currentIndex, 1);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, secondTrack);
    XCTAssertTrue(self.audioEngine.lastAutoplay);
}

- (void)test_urlFailure_multipleTrackQueue_advancesAndPostsChineseError {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];

    XCTestExpectation *notificationExpectation =
        [[XCTestExpectation alloc] initWithDescription:@"播放错误通知"];
    __block NSString *message = nil;
    id observer = [[NSNotificationCenter defaultCenter]
        addObserverForName:SpotifyPlaybackErrorDidOccurNotification
                    object:self.manager
                     queue:nil
                usingBlock:^(NSNotification *notification) {
        message = notification.userInfo[NSLocalizedDescriptionKey];
        [notificationExpectation fulfill];
    }];
    NSError *error = [NSError
        errorWithDomain:SpotifySongURLServiceErrorDomain
                   code:SpotifySongURLServiceErrorUnavailable
               userInfo:@{NSLocalizedDescriptionKey : SpotifyPlaybackCopyUnavailableTrack}];

    [self.audioEngine simulateURLFailure:error];
    [self waitForExpectations:@[notificationExpectation] timeout:1.0];
    [[NSNotificationCenter defaultCenter] removeObserver:observer];

    XCTAssertEqual(self.manager.currentIndex, 1);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, secondTrack);
    XCTAssertTrue(self.manager.isPlaying);
    XCTAssertEqualObjects(message, SpotifyPlaybackCopyUnavailableTrack);
}

- (void)test_urlFailure_singleTrackQueue_stopsWithoutInfiniteRetry {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    NSError *error = [NSError
        errorWithDomain:SpotifySongURLServiceErrorDomain
                   code:SpotifySongURLServiceErrorUnavailable
               userInfo:@{NSLocalizedDescriptionKey : SpotifyPlaybackCopyUnavailableTrack}];

    [self.audioEngine simulateURLFailure:error];

    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqual(self.audioEngine.loadCount, 1);
    XCTAssertEqual(self.audioEngine.stopCount, 1);
    XCTAssertFalse(self.manager.isPlaying);
}

- (void)test_playbackFailure_doesNotAdvanceAndPostsError {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];

    [self.audioEngine
        simulatePlaybackFailure:[NSError errorWithDomain:@"AVFoundation"
                                                   code:1
                                               userInfo:nil]];

    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqualObjects(self.manager.currentTrack, firstTrack);
    XCTAssertEqual(self.audioEngine.stopCount, 1);
    XCTAssertFalse(self.manager.isPlaying);
}

- (void)test_playAfterPlaybackFailure_reloadsCurrentTrack {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];

    [self.audioEngine
        simulatePlaybackFailure:[NSError errorWithDomain:@"AVFoundation"
                                                   code:1
                                               userInfo:nil]];
    XCTAssertFalse(self.manager.isPlaying);
    XCTAssertEqual(self.audioEngine.stopCount, 1);

    [self.manager play];

    XCTAssertEqual(self.audioEngine.loadCount, 2);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, firstTrack);
    XCTAssertTrue(self.audioEngine.lastAutoplay);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_playAfterSingleTrackURLFailure_reloadsCurrentTrack {
    SpotifyTrack *track = [self remoteTrackWithIdentifier:1 duration:180];
    [self.manager loadQueue:@[track] startIndex:0 autoplay:YES];
    NSError *error = [NSError
        errorWithDomain:SpotifySongURLServiceErrorDomain
                   code:SpotifySongURLServiceErrorUnavailable
               userInfo:@{NSLocalizedDescriptionKey : SpotifyPlaybackCopyUnavailableTrack}];

    [self.audioEngine simulateURLFailure:error];
    XCTAssertFalse(self.manager.isPlaying);
    XCTAssertEqual(self.audioEngine.stopCount, 1);

    [self.manager play];

    XCTAssertEqual(self.audioEngine.loadCount, 2);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, track);
    XCTAssertTrue(self.audioEngine.lastAutoplay);
    XCTAssertTrue(self.manager.isPlaying);
}

- (void)test_toggleShuffleTwentyTimes_keepsCurrentTrackAndRestoresOriginalNext {
    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray array];
    for (long long i = 1; i <= 12; i++) {
        [tracks addObject:[self remoteTrackWithIdentifier:i duration:180]];
    }
    [self.manager loadQueue:tracks startIndex:5 autoplay:YES];
    SpotifyTrack *anchorTrack = tracks[5];

    for (NSInteger i = 0; i < 20; i++) {
        [self.manager toggleShuffle];
        XCTAssertEqualObjects(self.manager.currentTrack, anchorTrack);
        XCTAssertEqualObjects(self.manager.sourceQueue, tracks);
    }

    XCTAssertFalse(self.manager.isShuffleEnabled);
    XCTAssertEqual(self.manager.currentIndex, 5);
    [self.manager playNext];
    XCTAssertEqual(self.manager.currentIndex, 6);
    XCTAssertEqualObjects(self.manager.currentTrack, tracks[6]);
}

- (void)test_playShuffledQueue_disablingShuffleRestoresOriginalOrder {
    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray array];
    for (long long i = 1; i <= 8; i++) {
        [tracks addObject:[self remoteTrackWithIdentifier:i duration:180]];
    }

    [self.manager playShuffledQueue:tracks];

    XCTAssertTrue(self.manager.isShuffleEnabled);
    XCTAssertEqualObjects(self.manager.sourceQueue, tracks);
    SpotifyTrack *playingTrack = self.manager.currentTrack;
    NSUInteger originalIndex = [tracks indexOfObject:playingTrack];
    XCTAssertNotEqual(originalIndex, NSNotFound);

    [self.manager setShuffleEnabled:NO];

    XCTAssertFalse(self.manager.isShuffleEnabled);
    XCTAssertEqualObjects(self.manager.queue, tracks);
    XCTAssertEqual(self.manager.currentIndex, (NSInteger)originalIndex);
    XCTAssertEqualObjects(self.manager.currentTrack, playingTrack);
}

- (void)test_repeatOne_automaticRestartsButManualNextAdvances {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];
    [self setRepeatMode:SpotifyPlaybackRepeatModeOne];

    [self.audioEngine simulateEnd];
    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqualObjects(self.manager.currentTrack, firstTrack);

    [self.manager playNext];
    XCTAssertEqual(self.manager.currentIndex, 1);
    XCTAssertEqualObjects(self.manager.currentTrack, secondTrack);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, secondTrack);
}

- (void)test_repeatOff_manualNextAndPreviousDoNotSilentlyWrap {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];
    [self setRepeatMode:SpotifyPlaybackRepeatModeOff];

    // At start: previous seeks to 0 instead of wrapping to track 2.
    [self.manager playPrevious];
    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqualObjects(self.manager.currentTrack, firstTrack);
    XCTAssertEqualWithAccuracy(self.audioEngine.lastSeekTime, 0.0, 0.001);

    // Move to end, then manual next does NOT wrap to track 1.
    [self.manager playNext];
    XCTAssertEqual(self.manager.currentIndex, 1);
    NSInteger loadsAtEnd = self.audioEngine.loadCount;
    [self.manager playNext];
    XCTAssertEqual(self.manager.currentIndex, 1);
    XCTAssertEqualObjects(self.manager.currentTrack, secondTrack);
    XCTAssertEqual(self.audioEngine.loadCount, loadsAtEnd);
}

- (void)test_queueMutationAPIs_insertNextAppendRemoveMoveAndClearUpcoming {
    SpotifyTrack *t1 = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *t2 = [self remoteTrackWithIdentifier:2 duration:190];
    SpotifyTrack *t3 = [self remoteTrackWithIdentifier:3 duration:200];
    SpotifyTrack *t4 = [self remoteTrackWithIdentifier:4 duration:210];
    SpotifyTrack *t5 = [self remoteTrackWithIdentifier:5 duration:220];

    [self.manager loadQueue:@[t1, t2] startIndex:0 autoplay:YES];
    [self.manager insertTrackNext:t3];
    [self.manager addTrackToQueue:t4];
    [self.manager addTracksToQueue:@[t5]];

    XCTAssertEqualObjects(self.manager.queue, (@[t1, t3, t2, t4, t5]));

    // Move track 4 to index 1.
    XCTAssertTrue([self.manager moveTrackFromIndex:3 toIndex:1]);
    XCTAssertEqualObjects(self.manager.queue, (@[t1, t4, t3, t2, t5]));
    XCTAssertEqual(self.manager.currentIndex, 0);

    // Remove current track (index 0) -> loads replacement track t4 and preserves autoplay.
    XCTAssertTrue([self.manager removeTrackAtIndex:0]);
    XCTAssertEqual(self.manager.currentIndex, 0);
    XCTAssertEqualObjects(self.manager.currentTrack, t4);
    XCTAssertEqualObjects(self.audioEngine.loadedTrack, t4);
    XCTAssertTrue(self.manager.isPlaying);

    // Clear upcoming leaves only current track.
    [self.manager clearUpcoming];
    XCTAssertEqualObjects(self.manager.queue, (@[t4]));
    XCTAssertEqual(self.manager.currentIndex, 0);
}

- (void)test_stateMutations_emitSingleStateNotificationPerOperation {
    SpotifyTrack *t1 = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *t2 = [self remoteTrackWithIdentifier:2 duration:190];
    SpotifyTrack *t3 = [self remoteTrackWithIdentifier:3 duration:200];

    __block NSInteger notificationCount = 0;
    id observer = [[NSNotificationCenter defaultCenter]
        addObserverForName:SpotifyPlaybackStateDidChangeNotification
                    object:self.manager
                     queue:nil
                usingBlock:^(NSNotification *notification) {
        (void)notification;
        notificationCount++;
    }];

    [self.manager loadQueue:@[t1, t2] startIndex:0 autoplay:YES];
    XCTAssertEqual(notificationCount, 1);

    notificationCount = 0;
    [self.manager addTracksToQueue:@[t3]];
    XCTAssertEqual(notificationCount, 1);

    notificationCount = 0;
    [self.manager toggleShuffle];
    XCTAssertEqual(notificationCount, 1);

    notificationCount = 0;
    [self.manager removeTrackAtIndex:0];
    XCTAssertEqual(notificationCount, 1);

    notificationCount = 0;
    NSError *error = [NSError
        errorWithDomain:SpotifySongURLServiceErrorDomain
                   code:SpotifySongURLServiceErrorUnavailable
               userInfo:@{NSLocalizedDescriptionKey : SpotifyPlaybackCopyUnavailableTrack}];
    [self.audioEngine simulateURLFailure:error];
    XCTAssertEqual(notificationCount, 1);

    [[NSNotificationCenter defaultCenter] removeObserver:observer];
}

- (void)test_likedTracks_supports150TracksUnlikeClearAndSortOrder {
    SpotifyTrack *first = [self remoteTrackWithIdentifier:1 duration:180];
    SpotifyTrack *last = [self remoteTrackWithIdentifier:150 duration:180];

    for (long long i = 1; i <= 150; i++) {
        XCTAssertTrue([self.manager toggleTrackLike:[self remoteTrackWithIdentifier:i duration:180]]);
    }

    XCTAssertEqual(self.manager.likedTracks.count, 150);
    XCTAssertTrue([self.manager isTrackLiked:first]);
    XCTAssertEqualObjects(self.manager.likedTracks.firstObject, last);
    XCTAssertEqualObjects(self.manager.likedTracks.lastObject, first);

    NSArray<SpotifyTrack *> *ascending = [self.manager likedTracksSortedAscending:YES];
    XCTAssertEqualObjects(ascending.firstObject, first);
    XCTAssertEqualObjects(ascending.lastObject, last);

    XCTAssertTrue([self.manager unlikeTrack:first]);
    XCTAssertFalse([self.manager isTrackLiked:first]);
    XCTAssertEqual(self.manager.likedTracks.count, 149);

    [self.manager clearLikedTracks];
    XCTAssertEqual(self.manager.likedTracks.count, 0);
}

- (void)test_trialPreview_reflectsAudioEngineStateAndResetsOnTrackChange {
    SpotifyTrack *firstTrack = [self remoteTrackWithIdentifier:1 duration:240];
    SpotifyTrack *secondTrack = [self remoteTrackWithIdentifier:2 duration:200];
    [self.manager loadQueue:@[firstTrack, secondTrack] startIndex:0 autoplay:YES];

    self.audioEngine.trialPreview = YES;
    self.audioEngine.trialDuration = 30.0;

    XCTAssertTrue(self.manager.isCurrentTrackTrialPreview);
    XCTAssertEqualWithAccuracy(self.manager.currentTrackTrialDuration, 30.0, 0.001);

    [self.manager playNext];

    XCTAssertFalse(self.manager.isCurrentTrackTrialPreview);
    XCTAssertEqualWithAccuracy(self.manager.currentTrackTrialDuration, 0.0, 0.001);
}

@end
