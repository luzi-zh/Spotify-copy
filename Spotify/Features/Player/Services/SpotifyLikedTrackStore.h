//
//  SpotifyLikedTrackStore.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLikedTrackStore : NSObject

@property (nonatomic, assign, readonly) NSUInteger count;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *tracks;

- (instancetype)init;
- (instancetype)initWithStorageURL:(NSURL *)storageURL
                      userDefaults:(NSUserDefaults *)userDefaults NS_DESIGNATED_INITIALIZER;

- (NSArray<SpotifyTrack *> *)tracksSortedByLikedDateAscending:(BOOL)ascending;
- (nullable NSDate *)likedDateForTrack:(nullable SpotifyTrack *)track;
- (BOOL)containsTrack:(nullable SpotifyTrack *)track;
- (BOOL)likeTrack:(SpotifyTrack *)track;
- (BOOL)unlikeTrack:(SpotifyTrack *)track;
- (BOOL)toggleTrack:(SpotifyTrack *)track;
- (BOOL)clearAllTracks;
- (void)replaceWithAuthoritativeTracks:(NSArray<SpotifyTrack *> *)tracks;

@end

NS_ASSUME_NONNULL_END
