//
//  SpotifyPlaybackManager.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifyPlaybackStateDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const SpotifyPlaybackProgressDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const SpotifyPlaybackLibraryDidChangeNotification;
FOUNDATION_EXPORT NSNotificationName const SpotifyPlaybackErrorDidOccurNotification;

typedef NS_ENUM(NSInteger, SpotifyPlaybackRepeatMode) {
    SpotifyPlaybackRepeatModeOff = 0,
    SpotifyPlaybackRepeatModeAll = 1,
    SpotifyPlaybackRepeatModeOne = 2
};

typedef NS_ENUM(NSInteger, SpotifyLikedTracksSource) {
    SpotifyLikedTracksSourceLocal = 0,
    SpotifyLikedTracksSourceCloud = 1
};

@interface SpotifyPlaybackManager : NSObject

@property (nonatomic, strong, readonly, nullable) SpotifyTrack *currentTrack;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *sourceQueue;
@property (nonatomic, copy, readonly) NSArray<NSNumber *> *playOrder;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *queue;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *recentTracks;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *likedTracks;
@property (nonatomic, assign, readonly) SpotifyLikedTracksSource likedTracksSource;
@property (nonatomic, copy, readonly) NSString *likedTracksSourceDescription;
@property (nonatomic, assign, readonly) NSInteger currentIndex;
@property (nonatomic, assign, readonly, getter=isPlaying) BOOL playing;
@property (nonatomic, assign, readonly, getter=isShuffleEnabled) BOOL shuffleEnabled;
@property (nonatomic, assign, readonly) SpotifyPlaybackRepeatMode repeatMode;
@property (nonatomic, assign, readonly) BOOL canPlayNext;
@property (nonatomic, assign, readonly) BOOL canPlayPrevious;
@property (nonatomic, assign, readonly) NSTimeInterval currentTime;
@property (nonatomic, assign, readonly) NSTimeInterval duration;
@property (nonatomic, assign, readonly) CGFloat progress;
@property (nonatomic, assign, readonly, getter=isCurrentTrackTrialPreview) BOOL currentTrackTrialPreview;
@property (nonatomic, assign, readonly) NSTimeInterval currentTrackTrialDuration;

+ (instancetype)sharedManager;

- (void)loadQueue:(NSArray<SpotifyTrack *> *)queue
       startIndex:(NSInteger)startIndex
         autoplay:(BOOL)autoplay;
- (void)playShuffledQueue:(NSArray<SpotifyTrack *> *)queue;
- (void)playTrack:(SpotifyTrack *)track inQueue:(NSArray<SpotifyTrack *> *)queue;
- (void)play;
- (void)pause;
- (void)togglePlayback;
- (void)seekToTime:(NSTimeInterval)time;
- (void)synchronizePlaybackTime;
- (void)playNext;
- (void)playPrevious;
- (void)playTrackAtIndex:(NSInteger)index;
- (void)insertTrackNext:(SpotifyTrack *)track;
- (void)addTrackToQueue:(SpotifyTrack *)track;
- (void)addTracksToQueue:(NSArray<SpotifyTrack *> *)tracks;
- (BOOL)removeTrackAtIndex:(NSInteger)index;
- (BOOL)moveTrackFromIndex:(NSInteger)fromIndex toIndex:(NSInteger)toIndex;
- (void)clearUpcoming;
- (void)setShuffleEnabled:(BOOL)shuffleEnabled;
- (void)toggleShuffle;
- (void)cycleRepeatMode;
- (BOOL)isTrackLiked:(SpotifyTrack *)track;
- (BOOL)toggleTrackLike:(SpotifyTrack *)track;
- (BOOL)unlikeTrack:(SpotifyTrack *)track;
- (void)clearLikedTracks;
- (NSArray<SpotifyTrack *> *)likedTracksSortedAscending:(BOOL)ascending;
- (void)applyRemoteLikedTracks:(NSArray<SpotifyTrack *> *)tracks;
- (void)resetLikedTracksSourceToLocal;
- (BOOL)isCurrentTrackLiked;
- (BOOL)toggleCurrentTrackLike;

@end

NS_ASSUME_NONNULL_END
