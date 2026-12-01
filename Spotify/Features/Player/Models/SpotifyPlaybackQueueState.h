//
//  SpotifyPlaybackQueueState.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyPlaybackManager.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyPlaybackQueueStepOutcome) {
    SpotifyPlaybackQueueStepOutcomeNone = 0,
    SpotifyPlaybackQueueStepOutcomeMovedToTrack = 1,
    SpotifyPlaybackQueueStepOutcomeRestartCurrent = 2,
    SpotifyPlaybackQueueStepOutcomeEndedAtBoundary = 3
};

typedef NS_ENUM(NSInteger, SpotifyPlaybackQueueRemoveOutcome) {
    SpotifyPlaybackQueueRemoveOutcomeInvalid = 0,
    SpotifyPlaybackQueueRemoveOutcomeRemovedOther = 1,
    SpotifyPlaybackQueueRemoveOutcomeEmptied = 2,
    SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent = 3,
    SpotifyPlaybackQueueRemoveOutcomeClampedCurrent = 4
};

typedef NSUInteger (^SpotifyPlaybackRandomIndexGenerator)(NSUInteger upperBound);

@interface SpotifyPlaybackQueueState : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *sourceQueue;
@property (nonatomic, copy, readonly) NSArray<NSNumber *> *playOrder;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *queue;
@property (nonatomic, assign, readonly) NSInteger currentIndex;
@property (nonatomic, strong, readonly, nullable) SpotifyTrack *currentTrack;
@property (nonatomic, assign, readonly, getter=isShuffleEnabled) BOOL shuffleEnabled;
@property (nonatomic, assign, readonly) NSUInteger count;

- (instancetype)init;
- (instancetype)initWithShuffleEnabled:(BOOL)shuffleEnabled
                  randomIndexGenerator:(nullable SpotifyPlaybackRandomIndexGenerator)randomIndexGenerator NS_DESIGNATED_INITIALIZER;

- (void)loadTracks:(NSArray<SpotifyTrack *> *)tracks
        startIndex:(NSInteger)startIndex;
- (void)loadShuffledTracks:(NSArray<SpotifyTrack *> *)tracks;
- (BOOL)updateShuffleEnabled:(BOOL)shuffleEnabled;
- (BOOL)selectIndex:(NSInteger)index;
- (BOOL)insertTrackNext:(SpotifyTrack *)track;
- (BOOL)appendTrack:(SpotifyTrack *)track;
- (BOOL)appendTracks:(NSArray<SpotifyTrack *> *)tracks;
- (SpotifyPlaybackQueueRemoveOutcome)removeTrackAtIndex:(NSInteger)index
                                             repeatMode:(SpotifyPlaybackRepeatMode)repeatMode;
- (BOOL)moveTrackFromIndex:(NSInteger)fromIndex toIndex:(NSInteger)toIndex;
- (BOOL)clearUpcoming;
- (SpotifyPlaybackQueueStepOutcome)stepNextWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode
                                                automatic:(BOOL)automatic;
- (SpotifyPlaybackQueueStepOutcome)stepPreviousWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode
                                                  currentTime:(NSTimeInterval)currentTime;
- (BOOL)canStepNextWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode;
- (BOOL)canStepPreviousWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode;

@end

NS_ASSUME_NONNULL_END
