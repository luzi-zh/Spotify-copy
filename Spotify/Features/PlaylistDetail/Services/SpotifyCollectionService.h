//
//  SpotifyCollectionService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyPage.h"

@class SpotifyTrack;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyCollectionServiceCompletion)(
    NSArray<SpotifyTrack *> * _Nullable tracks,
    NSError * _Nullable error);

typedef void (^SpotifyCollectionPageCompletion)(
    SpotifyPage<SpotifyTrack *> * _Nullable page,
    NSError * _Nullable error);

@interface SpotifyCollectionService : NSObject

- (void)fetchTracksForCollection:(SpotifyTrack *)collection
                      completion:(SpotifyCollectionServiceCompletion)completion;

- (void)fetchPageForCollection:(SpotifyTrack *)collection
                        offset:(NSInteger)offset
                         limit:(NSInteger)limit
                   bypassCache:(BOOL)bypassCache
                    completion:(SpotifyCollectionPageCompletion)completion;

- (void)cancel;

@end

NS_ASSUME_NONNULL_END
