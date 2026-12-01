//
//  SpotifySearchDiscoveryService.m
//  Spotify
//

#import "SpotifySearchDiscoveryService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifySearchSuggestion.h"
#import <YYModel/YYModel.h>

@interface SpotifyHotSearchItemDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *searchWord;
@property (nonatomic, strong, nullable) NSNumber *score;
@end

@implementation SpotifyHotSearchItemDTO
@end

@interface SpotifySearchSuggestItemDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *keyword;
@end

@implementation SpotifySearchSuggestItemDTO
@end

@interface SpotifySearchDiscoveryService ()

@property (nonatomic, strong, nullable) SpotifyAPITask *hotSearchTask;
@property (nonatomic, strong, nullable) SpotifyAPITask *suggestionTask;

@end

@implementation SpotifySearchDiscoveryService

- (void)dealloc {
    [self cancel];
}

- (void)cancel {
    [self.hotSearchTask cancel];
    self.hotSearchTask = nil;
    [self.suggestionTask cancel];
    self.suggestionTask = nil;
}

- (void)fetchHotSearchesWithCompletion:(SpotifySearchDiscoveryCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self.hotSearchTask cancel];
    __weak typeof(self) weakSelf = self;
    self.hotSearchTask = [[SpotifyAPIClient sharedClient]
        GET:@"search/hot/detail"
      query:nil
cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        self.hotSearchTask = nil;
        if (error) {
            completion(nil, error);
            return;
        }
        NSArray<SpotifyHotSearchItemDTO *> *items = [NSArray
            yy_modelArrayWithClass:[SpotifyHotSearchItemDTO class]
                              json:response[@"data"] ?: @[]];
        NSMutableArray<SpotifySearchSuggestion *> *suggestions =
            [NSMutableArray array];
        for (NSInteger index = 0; index < (NSInteger)items.count && index < 8; index++) {
            SpotifyHotSearchItemDTO *item = items[(NSUInteger)index];
            NSString *keyword = item.searchWord;
            if (keyword.length == 0) {
                continue;
            }
            NSString *detailText = item.score
                ? [NSString stringWithFormat:@"%@ 热度",
                   [self compactNumberString:item.score.doubleValue]]
                : @"热门搜索";
            [suggestions addObject:[[SpotifySearchSuggestion alloc]
                initWithKeyword:keyword
                     detailText:detailText
                           rank:index + 1]];
        }
        completion(suggestions, nil);
    }];
}

- (void)fetchSuggestionsForKeywords:(NSString *)keywords
                         completion:(SpotifySearchDiscoveryCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self.suggestionTask cancel];
    NSString *query = [keywords
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (query.length == 0) {
        completion(@[], nil);
        return;
    }

    __weak typeof(self) weakSelf = self;
    self.suggestionTask = [[SpotifyAPIClient sharedClient]
        GET:@"search/suggest"
      query:@{@"keywords" : query, @"type" : @"mobile"}
cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        self.suggestionTask = nil;
        if (error) {
            completion(nil, error);
            return;
        }
        NSDictionary<NSString *, id> *result =
            [SpotifyJSON dictionaryForKey:@"result" inDictionary:response];
        NSArray<SpotifySearchSuggestItemDTO *> *items = [NSArray
            yy_modelArrayWithClass:[SpotifySearchSuggestItemDTO class]
                              json:result[@"allMatch"] ?: @[]];
        NSMutableArray<SpotifySearchSuggestion *> *suggestions =
            [NSMutableArray array];
        NSMutableSet<NSString *> *seen = [NSMutableSet set];
        for (SpotifySearchSuggestItemDTO *item in items) {
            NSString *keyword = item.keyword;
            if (keyword.length == 0 || [seen containsObject:keyword]) {
                continue;
            }
            [seen addObject:keyword];
            [suggestions addObject:[[SpotifySearchSuggestion alloc]
                initWithKeyword:keyword
                     detailText:@"搜索关键词"
                           rank:0]];
            if (suggestions.count == 6) {
                break;
            }
        }
        completion(suggestions, nil);
    }];
}

- (NSString *)compactNumberString:(double)value {
    if (value >= 10000.0) {
        return [NSString stringWithFormat:@"%.1f 万", value / 10000.0];
    }
    return [NSString stringWithFormat:@"%.0f", value];
}

@end
