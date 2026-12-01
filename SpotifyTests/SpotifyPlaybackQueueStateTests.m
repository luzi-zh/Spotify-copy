//
//  SpotifyPlaybackQueueStateTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyPlaybackQueueState.h"

@interface SpotifyPlaybackQueueStateTests : XCTestCase
@end

@implementation SpotifyPlaybackQueueStateTests

- (NSArray<SpotifyTrack *> *)tracksWithCount:(NSInteger)count {
    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    for (NSInteger i = 1; i <= count; i++) {
        SpotifyTrack *track = [[SpotifyTrack alloc]
            initWithTitle:[NSString stringWithFormat:@"曲目 %ld", (long)i]
                   artist:@"测试歌手"
             artworkTitle:@"测试专辑"
        artworkURLString:nil
             paletteIndex:0
          durationSeconds:180 + i
               remoteType:SpotifyTrackRemoteTypeSong
                 remoteID:i
            remoteSongID:i
                itemCount:0];
        [tracks addObject:track];
    }
    return [tracks copy];
}

- (void)test_toggleShuffleTwentyTimes_keepsCurrentTrackAndRestoresOriginalOrder {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:10];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:4];
    SpotifyTrack *expectedCurrent = tracks[4];

    for (NSInteger i = 0; i < 20; i++) {
        [state updateShuffleEnabled:!state.isShuffleEnabled];
        XCTAssertEqualObjects(state.currentTrack, expectedCurrent);
        XCTAssertEqual(state.queue.count, tracks.count);
        XCTAssertEqual(state.playOrder.count, tracks.count);
        XCTAssertEqualObjects(state.sourceQueue, tracks);
    }

    XCTAssertFalse(state.isShuffleEnabled);
    XCTAssertEqual(state.currentIndex, 4);
    XCTAssertEqualObjects(state.queue, tracks);

    SpotifyPlaybackQueueStepOutcome outcome =
        [state stepNextWithRepeatMode:SpotifyPlaybackRepeatModeOff automatic:NO];
    XCTAssertEqual(outcome, SpotifyPlaybackQueueStepOutcomeMovedToTrack);
    XCTAssertEqual(state.currentIndex, 5);
    XCTAssertEqualObjects(state.currentTrack, tracks[5]);
}

- (void)test_loadShuffledTracks_preservesSourceQueueAndRestoresOrderWhenDisablingShuffle {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:8];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadShuffledTracks:tracks];

    XCTAssertTrue(state.isShuffleEnabled);
    XCTAssertEqualObjects(state.sourceQueue, tracks);
    XCTAssertEqual(state.currentIndex, 0);
    SpotifyTrack *picked = state.currentTrack;
    XCTAssertNotNil(picked);
    NSUInteger originalIndex = [tracks indexOfObject:picked];
    XCTAssertNotEqual(originalIndex, NSNotFound);

    [state updateShuffleEnabled:NO];

    XCTAssertFalse(state.isShuffleEnabled);
    XCTAssertEqualObjects(state.queue, tracks);
    XCTAssertEqual(state.currentIndex, (NSInteger)originalIndex);
    XCTAssertEqualObjects(state.currentTrack, picked);
}

- (void)test_fisherYates_deterministicGenerator_producesExpectedPermutation {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:5];
    // Always pick index 0 for swap in Fisher-Yates -> deterministic rotation.
    SpotifyPlaybackQueueState *state =
        [[SpotifyPlaybackQueueState alloc] initWithShuffleEnabled:NO
                                             randomIndexGenerator:^NSUInteger(NSUInteger upperBound) {
        (void)upperBound;
        return 0;
    }];
    [state loadTracks:tracks startIndex:2];
    [state updateShuffleEnabled:YES];

    XCTAssertEqual(state.currentIndex, 0);
    XCTAssertEqualObjects(state.currentTrack, tracks[2]);
    // Remaining before shuffle: [0, 1, 3, 4].
    // i=3 swap(3,0) -> [4,1,3,0]; i=2 swap(2,0) -> [3,1,4,0]; i=1 swap(1,0) -> [1,3,4,0].
    NSArray<NSNumber *> *expectedOrder = @[@2, @1, @3, @4, @0];
    XCTAssertEqualObjects(state.playOrder, expectedOrder);
}

- (void)test_insertTrackNext_andAppendTrack_haveDistinctSemantics {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:3];
    SpotifyTrack *nextTrack = [self tracksWithCount:4][3];
    SpotifyTrack *tailTrack = [[SpotifyTrack alloc]
        initWithTitle:@"队尾曲目"
               artist:@"测试歌手"
         artworkTitle:@"测试"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:210
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:99
        remoteSongID:99
            itemCount:0];

    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:0];

    [state insertTrackNext:nextTrack];
    [state appendTrack:tailTrack];

    XCTAssertEqual(state.currentIndex, 0);
    XCTAssertEqualObjects(state.queue[0], tracks[0]);
    XCTAssertEqualObjects(state.queue[1], nextTrack);
    XCTAssertEqualObjects(state.queue[2], tracks[1]);
    XCTAssertEqualObjects(state.queue[3], tracks[2]);
    XCTAssertEqualObjects(state.queue[4], tailTrack);
}

- (void)test_removeTrackAtIndex_adjustsCurrentIndexProperly {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:4];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:2]; // playing track 3

    // Remove before current -> currentIndex shifts down, same current track.
    SpotifyPlaybackQueueRemoveOutcome beforeOutcome =
        [state removeTrackAtIndex:0 repeatMode:SpotifyPlaybackRepeatModeOff];
    XCTAssertEqual(beforeOutcome, SpotifyPlaybackQueueRemoveOutcomeRemovedOther);
    XCTAssertEqual(state.currentIndex, 1);
    XCTAssertEqualObjects(state.currentTrack, tracks[2]);

    // Remove current (middle) -> index stays 1, points to track 4.
    SpotifyPlaybackQueueRemoveOutcome currentOutcome =
        [state removeTrackAtIndex:1 repeatMode:SpotifyPlaybackRepeatModeOff];
    XCTAssertEqual(currentOutcome, SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent);
    XCTAssertEqual(state.currentIndex, 1);
    XCTAssertEqualObjects(state.currentTrack, tracks[3]);

    // Remove current (last) with repeatOff -> clamps to 0 (track 2).
    SpotifyPlaybackQueueRemoveOutcome lastOutcome =
        [state removeTrackAtIndex:1 repeatMode:SpotifyPlaybackRepeatModeOff];
    XCTAssertEqual(lastOutcome, SpotifyPlaybackQueueRemoveOutcomeClampedCurrent);
    XCTAssertEqual(state.currentIndex, 0);
    XCTAssertEqualObjects(state.currentTrack, tracks[1]);

    // Remove only remaining track -> emptied.
    SpotifyPlaybackQueueRemoveOutcome emptyOutcome =
        [state removeTrackAtIndex:0 repeatMode:SpotifyPlaybackRepeatModeOff];
    XCTAssertEqual(emptyOutcome, SpotifyPlaybackQueueRemoveOutcomeEmptied);
    XCTAssertEqual(state.count, 0);
    XCTAssertNil(state.currentTrack);
}

- (void)test_removeLastCurrentTrack_repeatAll_wrapsToZero {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:3];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:2];

    SpotifyPlaybackQueueRemoveOutcome outcome =
        [state removeTrackAtIndex:2 repeatMode:SpotifyPlaybackRepeatModeAll];

    XCTAssertEqual(outcome, SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent);
    XCTAssertEqual(state.currentIndex, 0);
    XCTAssertEqualObjects(state.currentTrack, tracks[0]);
}

- (void)test_moveTrackFromIndexToIndex_keepsCurrentTrackInvariant {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:4];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:1]; // track 2

    XCTAssertTrue([state moveTrackFromIndex:0 toIndex:2]);
    XCTAssertEqual(state.currentIndex, 0);
    XCTAssertEqualObjects(state.currentTrack, tracks[1]);

    XCTAssertTrue([state moveTrackFromIndex:0 toIndex:3]);
    XCTAssertEqual(state.currentIndex, 3);
    XCTAssertEqualObjects(state.currentTrack, tracks[1]);

    XCTAssertTrue([state moveTrackFromIndex:1 toIndex:3]);
    XCTAssertEqual(state.currentIndex, 2);
    XCTAssertEqualObjects(state.currentTrack, tracks[1]);
}

- (void)test_moveTrackInShuffleMode_doesNotMutateSourceQueueOrder {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:5];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:0];
    [state updateShuffleEnabled:YES];

    SpotifyTrack *movedTrack = state.queue[4];
    XCTAssertTrue([state moveTrackFromIndex:4 toIndex:1]);
    XCTAssertEqualObjects(state.queue[1], movedTrack);
    XCTAssertEqualObjects(state.sourceQueue, tracks);

    [state updateShuffleEnabled:NO];
    XCTAssertEqualObjects(state.queue, tracks);
    XCTAssertEqualObjects(state.currentTrack, tracks[0]);
}

- (void)test_clearUpcoming_removesTracksAfterCurrentAndKeepsCurrentIntact {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:5];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:2];

    XCTAssertTrue([state clearUpcoming]);
    XCTAssertEqual(state.count, 3);
    XCTAssertEqual(state.currentIndex, 2);
    XCTAssertEqualObjects(state.currentTrack, tracks[2]);
    XCTAssertFalse([state clearUpcoming]);
}

- (void)test_stepNextAndPrevious_respectRepeatModesAtBoundaries {
    NSArray<SpotifyTrack *> *tracks = [self tracksWithCount:2];
    SpotifyPlaybackQueueState *state = [[SpotifyPlaybackQueueState alloc] init];
    [state loadTracks:tracks startIndex:1];

    // RepeatOff at end: manual next does NOT wrap; automatic end pauses at boundary.
    XCTAssertEqual([state stepNextWithRepeatMode:SpotifyPlaybackRepeatModeOff automatic:NO],
                   SpotifyPlaybackQueueStepOutcomeNone);
    XCTAssertEqual(state.currentIndex, 1);
    XCTAssertEqual([state stepNextWithRepeatMode:SpotifyPlaybackRepeatModeOff automatic:YES],
                   SpotifyPlaybackQueueStepOutcomeEndedAtBoundary);

    // RepeatOne: automatic restarts current; manual next advances/wraps.
    XCTAssertEqual([state stepNextWithRepeatMode:SpotifyPlaybackRepeatModeOne automatic:YES],
                   SpotifyPlaybackQueueStepOutcomeRestartCurrent);
    XCTAssertEqual(state.currentIndex, 1);
    XCTAssertEqual([state stepNextWithRepeatMode:SpotifyPlaybackRepeatModeOne automatic:NO],
                   SpotifyPlaybackQueueStepOutcomeMovedToTrack);
    XCTAssertEqual(state.currentIndex, 0);

    // RepeatOff at start: manual previous restarts current instead of wrapping.
    XCTAssertEqual([state stepPreviousWithRepeatMode:SpotifyPlaybackRepeatModeOff currentTime:1.0],
                   SpotifyPlaybackQueueStepOutcomeRestartCurrent);
    XCTAssertEqual(state.currentIndex, 0);

    // RepeatAll at start: manual previous wraps to end.
    XCTAssertEqual([state stepPreviousWithRepeatMode:SpotifyPlaybackRepeatModeAll currentTime:1.0],
                   SpotifyPlaybackQueueStepOutcomeMovedToTrack);
    XCTAssertEqual(state.currentIndex, 1);
}

@end
