//
//  SpotifyLikedSyncService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyLikedSyncCompletion)(NSArray<SpotifyTrack *> * _Nullable tracks,
                                           NSError * _Nullable error);

@interface SpotifyLikedSyncService : NSObject

- (void)syncLikedTracksForUserID:(long long)userID
                      completion:(nullable SpotifyLikedSyncCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
