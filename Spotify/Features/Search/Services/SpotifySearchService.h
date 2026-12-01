//
//  SpotifySearchService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyPage.h"

@class SpotifySearchResult;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifySearchServiceCompletion)(
    NSArray<SpotifySearchResult *> * _Nullable results,
    NSError * _Nullable error);

typedef void (^SpotifySearchPageCompletion)(
    SpotifyPage<SpotifySearchResult *> * _Nullable page,
    NSError * _Nullable error);

@interface SpotifySearchService : NSObject

- (void)searchWithKeywords:(NSString *)keywords
                completion:(SpotifySearchServiceCompletion)completion;

- (void)searchWithKeywords:(NSString *)keywords
                      type:(NSInteger)type
                    offset:(NSInteger)offset
                     limit:(NSInteger)limit
                completion:(SpotifySearchPageCompletion)completion;

- (void)cancel;

@end

NS_ASSUME_NONNULL_END
