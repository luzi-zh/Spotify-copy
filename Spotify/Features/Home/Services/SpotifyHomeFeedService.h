//
//  SpotifyHomeFeedService.h
//  Spotify
//

#import <Foundation/Foundation.h>

@class SpotifyHomeFeedModel;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyHomeFeedServiceCompletion)(
    SpotifyHomeFeedModel * _Nullable feed,
    NSError * _Nullable error);

@interface SpotifyHomeFeedService : NSObject

- (void)fetchFeedWithCompletion:(SpotifyHomeFeedServiceCompletion)completion;
- (void)fetchFeedBypassingCache:(BOOL)bypassCache
                     completion:(SpotifyHomeFeedServiceCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
