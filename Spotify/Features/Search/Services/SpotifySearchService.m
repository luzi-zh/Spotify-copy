//
//  SpotifySearchService.m
//  Spotify
//

#import "SpotifySearchService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifySearchResult.h"

@interface SpotifySearchService ()

@property (nonatomic, strong) NSMutableArray<SpotifyAPITask *> *activeTasks;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifySearchService

- (instancetype)init {
    self = [super init];
    if (self) {
        _activeTasks = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc {
    [self cancel];
}

- (void)cancel {
    self.requestSerial += 1;
    NSArray<SpotifyAPITask *> *tasks = [self.activeTasks copy];
    [self.activeTasks removeAllObjects];
    for (SpotifyAPITask *task in tasks) {
        [task cancel];
    }
}

- (void)searchWithKeywords:(NSString *)keywords
                completion:(SpotifySearchServiceCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self cancel];
    NSString *query = [keywords
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (query.length == 0) {
        completion(@[], nil);
        return;
    }

    NSUInteger serial = self.requestSerial;
    SpotifyAPIClient *client = [SpotifyAPIClient sharedClient];

    NSMutableArray<SpotifySearchResult *> *songs = [NSMutableArray array];
    NSMutableArray<SpotifySearchResult *> *albums = [NSMutableArray array];
    NSMutableArray<SpotifySearchResult *> *artists = [NSMutableArray array];
    NSMutableArray<SpotifySearchResult *> *playlists = [NSMutableArray array];
    NSMutableArray<SpotifySearchResult *> *radios = [NSMutableArray array];
    __block NSError *lastError = nil;
    __block NSInteger successfulRequests = 0;
    __block NSInteger remaining = 5;

    __weak typeof(self) weakSelf = self;
    void (^finishIfDone)(void) = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        remaining -= 1;
        if (remaining > 0) {
            return;
        }
        [self.activeTasks removeAllObjects];
        if (successfulRequests == 0) {
            completion(nil, lastError);
            return;
        }
        NSMutableArray<SpotifySearchResult *> *results = [NSMutableArray array];
        [results addObjectsFromArray:songs];
        [results addObjectsFromArray:albums];
        [results addObjectsFromArray:artists];
        [results addObjectsFromArray:playlists];
        [results addObjectsFromArray:radios];
        completion([results copy], nil);
    };

    void (^searchType)(NSInteger, NSString *,
                       void (^)(NSDictionary<NSString *, id> *)) =
        ^(NSInteger type, NSString *resultKey,
          void (^consume)(NSDictionary<NSString *, id> *item)) {
        SpotifyAPITask *task = [client GET:@"cloudsearch"
                                     query:@{@"keywords" : query,
                                             @"type" : @(type),
                                             @"limit" : @6,
                                             @"offset" : @0}
                               cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
                                completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || serial != self.requestSerial) {
                return;
            }
            if (error) {
                lastError = error;
            } else {
                successfulRequests++;
                NSDictionary<NSString *, id> *result =
                    [SpotifyJSON dictionaryForKey:@"result" inDictionary:response];
                NSArray<NSDictionary<NSString *, id> *> *items =
                    [SpotifyJSON dictionaryArrayForKey:resultKey inDictionary:result];
                for (NSDictionary<NSString *, id> *item in items) {
                    consume(item);
                }
            }
            finishIfDone();
        }];
        if (task != nil) {
            [self.activeTasks addObject:task];
        }
    };

    searchType(1, @"songs", ^(NSDictionary<NSString *, id> *item) {
        SpotifyTrack *track = [SpotifyNetEaseMapper songFromDictionary:item];
        if (track) {
            [songs addObject:[[SpotifySearchResult alloc]
                initWithTrack:track
                         kind:SpotifySearchResultKindTrack
                    typeTitle:@"歌曲"]];
        }
    });

    searchType(10, @"albums", ^(NSDictionary<NSString *, id> *item) {
        SpotifyTrack *track = [SpotifyNetEaseMapper albumFromDictionary:item];
        if (track) {
            [albums addObject:[[SpotifySearchResult alloc]
                initWithTrack:track
                         kind:SpotifySearchResultKindCollection
                    typeTitle:@"专辑"]];
        }
    });

    searchType(100, @"artists", ^(NSDictionary<NSString *, id> *item) {
        SpotifyTrack *track = [SpotifyNetEaseMapper artistFromDictionary:item];
        if (track) {
            [artists addObject:[[SpotifySearchResult alloc]
                initWithTrack:track
                         kind:SpotifySearchResultKindCollection
                    typeTitle:@"艺人"]];
        }
    });

    searchType(1000, @"playlists", ^(NSDictionary<NSString *, id> *item) {
        SpotifyTrack *track = [SpotifyNetEaseMapper playlistFromDictionary:item];
        if (track) {
            [playlists addObject:[[SpotifySearchResult alloc]
                initWithTrack:track
                         kind:SpotifySearchResultKindCollection
                    typeTitle:@"歌单"]];
        }
    });

    searchType(1009, @"djRadios", ^(NSDictionary<NSString *, id> *item) {
        SpotifyTrack *track = [SpotifyNetEaseMapper radioFromDictionary:item];
        if (track) {
            [radios addObject:[[SpotifySearchResult alloc]
                initWithTrack:track
                         kind:SpotifySearchResultKindCollection
                    typeTitle:@"播客"]];
        }
    });
}

- (void)searchWithKeywords:(NSString *)keywords
                      type:(NSInteger)type
                    offset:(NSInteger)offset
                     limit:(NSInteger)limit
                completion:(SpotifySearchPageCompletion)completion {
    if (completion == nil) {
        return;
    }
    NSString *query = [keywords
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (query.length == 0) {
        completion([SpotifyPage emptyPage], nil);
        return;
    }

    NSInteger safeOffset = MAX(0, offset);
    NSInteger safeLimit = MAX(1, limit);
    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *task = nil;
    task = [[SpotifyAPIClient sharedClient]
        GET:@"cloudsearch"
      query:@{@"keywords" : query,
              @"type" : @(type),
              @"limit" : @(safeLimit),
              @"offset" : @(safeOffset)}
cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (task != nil) {
            [self.activeTasks removeObject:task];
        }
        if (error != nil) {
            completion(nil, error);
            return;
        }
        NSDictionary<NSString *, id> *result =
            [SpotifyJSON dictionaryForKey:@"result" inDictionary:response];
        NSString *listKey = @"songs";
        NSString *countKey = @"songCount";
        switch (type) {
            case 10:
                listKey = @"albums";
                countKey = @"albumCount";
                break;
            case 100:
                listKey = @"artists";
                countKey = @"artistCount";
                break;
            case 1000:
                listKey = @"playlists";
                countKey = @"playlistCount";
                break;
            case 1009:
                listKey = @"djRadios";
                countKey = @"djRadiosCount";
                break;
            default:
                break;
        }

        NSArray<NSDictionary<NSString *, id> *> *rawItems =
            [SpotifyJSON dictionaryArrayForKey:listKey inDictionary:result];
        NSMutableArray<SpotifySearchResult *> *parsed =
            [NSMutableArray arrayWithCapacity:rawItems.count];
        for (NSDictionary<NSString *, id> *item in rawItems) {
            SpotifySearchResult *entry = [self searchResultFromItem:item type:type];
            if (entry != nil) {
                [parsed addObject:entry];
            }
        }
        NSInteger total = [SpotifyJSON integerForKey:countKey
                                        inDictionary:result
                                        defaultValue:safeOffset + (NSInteger)parsed.count];
        BOOL hasMore = (safeOffset + (NSInteger)parsed.count) < total &&
                       (NSInteger)rawItems.count >= safeLimit;
        SpotifyPage<SpotifySearchResult *> *page =
            [[SpotifyPage alloc] initWithItems:parsed
                                        offset:safeOffset
                                         total:total
                                       hasMore:hasMore];
        completion(page, nil);
    }];
    if (task != nil) {
        [self.activeTasks addObject:task];
    }
}

- (nullable SpotifySearchResult *)searchResultFromItem:(NSDictionary<NSString *, id> *)item
                                                  type:(NSInteger)type {
    switch (type) {
        case 1: {
            SpotifyTrack *track = [SpotifyNetEaseMapper songFromDictionary:item];
            return track ? [[SpotifySearchResult alloc] initWithTrack:track
                                                                 kind:SpotifySearchResultKindTrack
                                                            typeTitle:@"歌曲"] : nil;
        }
        case 10: {
            SpotifyTrack *track = [SpotifyNetEaseMapper albumFromDictionary:item];
            return track ? [[SpotifySearchResult alloc] initWithTrack:track
                                                                 kind:SpotifySearchResultKindCollection
                                                            typeTitle:@"专辑"] : nil;
        }
        case 100: {
            SpotifyTrack *track = [SpotifyNetEaseMapper artistFromDictionary:item];
            return track ? [[SpotifySearchResult alloc] initWithTrack:track
                                                                 kind:SpotifySearchResultKindCollection
                                                            typeTitle:@"艺人"] : nil;
        }
        case 1000: {
            SpotifyTrack *track = [SpotifyNetEaseMapper playlistFromDictionary:item];
            return track ? [[SpotifySearchResult alloc] initWithTrack:track
                                                                 kind:SpotifySearchResultKindCollection
                                                            typeTitle:@"歌单"] : nil;
        }
        case 1009: {
            SpotifyTrack *track = [SpotifyNetEaseMapper radioFromDictionary:item];
            return track ? [[SpotifySearchResult alloc] initWithTrack:track
                                                                 kind:SpotifySearchResultKindCollection
                                                            typeTitle:@"播客"] : nil;
        }
        default:
            return nil;
    }
}

@end
