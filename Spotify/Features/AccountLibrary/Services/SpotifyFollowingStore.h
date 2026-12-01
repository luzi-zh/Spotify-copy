//
//  SpotifyFollowingStore.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifyFollowingDidChangeNotification;

typedef void (^SpotifyFollowingRefreshCompletion)(NSArray<SpotifyTrack *> * _Nullable artists,
                                                  NSError * _Nullable error);

@interface SpotifyFollowingStore : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *artists;
@property (nonatomic, assign, readonly) NSInteger followedCount;

+ (instancetype)sharedStore;

- (BOOL)isArtistFollowed:(SpotifyTrack *)artist;
- (BOOL)toggleArtistFollowed:(SpotifyTrack *)artist;
- (void)refreshFromRemoteWithCompletion:(nullable SpotifyFollowingRefreshCompletion)completion;
- (void)clearLocalState;

@end

NS_ASSUME_NONNULL_END
