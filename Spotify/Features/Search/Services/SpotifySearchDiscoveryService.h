//
//  SpotifySearchDiscoveryService.h
//  Spotify
//

#import <Foundation/Foundation.h>

@class SpotifySearchSuggestion;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifySearchDiscoveryCompletion)(
    NSArray<SpotifySearchSuggestion *> * _Nullable suggestions,
    NSError * _Nullable error);

@interface SpotifySearchDiscoveryService : NSObject

- (void)fetchHotSearchesWithCompletion:(SpotifySearchDiscoveryCompletion)completion;
- (void)fetchSuggestionsForKeywords:(NSString *)keywords
                         completion:(SpotifySearchDiscoveryCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
