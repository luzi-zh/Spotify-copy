//
//  SpotifyCollectionService.m
//  Spotify
//

#import "SpotifyCollectionService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifyTrack.h"

static NSString * const SpotifyCollectionErrorDomain =
    @"SpotifyCollectionErrorDomain";

@interface SpotifyCollectionService ()

@property (nonatomic, strong, nullable) SpotifyAPITask *activeTask;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifyCollectionService

- (void)dealloc {
    [self cancel];
}

- (void)cancel {
    self.requestSerial += 1;
    [self.activeTask cancel];
    self.activeTask = nil;
}

- (void)fetchTracksForCollection:(SpotifyTrack *)collection
                      completion:(SpotifyCollectionServiceCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self fetchPageForCollection:collection
                          offset:0
                           limit:100
                     bypassCache:NO
                      completion:^(SpotifyPage<SpotifyTrack *> *page, NSError *error) {
        if (error != nil) {
            completion(nil, error);
            return;
        }
        completion(page.items ?: @[], nil);
    }];
}

- (void)fetchPageForCollection:(SpotifyTrack *)collection
                        offset:(NSInteger)offset
                         limit:(NSInteger)limit
                   bypassCache:(BOOL)bypassCache
                    completion:(SpotifyCollectionPageCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self cancel];

    if (collection.isPlayable) {
        SpotifyPage<SpotifyTrack *> *page =
            [[SpotifyPage alloc] initWithItems:@[collection]
                                        offset:0
                                         total:1
                                       hasMore:NO];
        completion(page, nil);
        return;
    }

    NSInteger safeOffset = MAX(0, offset);
    NSInteger safeLimit = MAX(1, limit);
    NSUInteger serial = self.requestSerial;
    SpotifyAPIClient *client = [SpotifyAPIClient sharedClient];
    SpotifyAPICachePolicy policy = bypassCache
        ? SpotifyAPICachePolicyReloadIgnoringCache
        : SpotifyAPICachePolicyMemoryThenNetwork;

    __weak typeof(self) weakSelf = self;
    switch (collection.remoteType) {
        case SpotifyTrackRemoteTypePlaylist: {
            self.activeTask = [client GET:@"playlist/track/all"
                                    query:@{@"id" : @(collection.remoteID),
                                            @"limit" : @(safeLimit),
                                            @"offset" : @(safeOffset)}
                              cachePolicy:policy
                               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
                __strong typeof(weakSelf) self = weakSelf;
                if (!self || serial != self.requestSerial) {
                    return;
                }
                self.activeTask = nil;
                if (error != nil) {
                    completion(nil, error);
                    return;
                }
                NSArray<SpotifyTrack *> *tracks =
                    [self parseSongsFromArray:[SpotifyJSON dictionaryArrayForKey:@"songs"
                                                                    inDictionary:response]];
                NSInteger total = collection.itemCount > 0
                    ? collection.itemCount
                    : safeOffset + (NSInteger)tracks.count;
                BOOL hasMore = (NSInteger)tracks.count >= safeLimit &&
                               (safeOffset + (NSInteger)tracks.count) < total;
                SpotifyPage<SpotifyTrack *> *page =
                    [[SpotifyPage alloc] initWithItems:tracks
                                                offset:safeOffset
                                                 total:total
                                               hasMore:hasMore];
                completion(page, nil);
            }];
            break;
        }
        case SpotifyTrackRemoteTypeAlbum: {
            self.activeTask = [client GET:@"album"
                                    query:@{@"id" : @(collection.remoteID)}
                              cachePolicy:policy
                               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
                __strong typeof(weakSelf) self = weakSelf;
                if (!self || serial != self.requestSerial) {
                    return;
                }
                self.activeTask = nil;
                if (error != nil) {
                    completion(nil, error);
                    return;
                }
                NSArray<SpotifyTrack *> *tracks =
                    [self parseSongsFromArray:[SpotifyJSON dictionaryArrayForKey:@"songs"
                                                                    inDictionary:response]];
                SpotifyPage<SpotifyTrack *> *page =
                    [[SpotifyPage alloc] initWithItems:tracks
                                                offset:0
                                                 total:(NSInteger)tracks.count
                                               hasMore:NO];
                completion(page, nil);
            }];
            break;
        }
        case SpotifyTrackRemoteTypeArtist: {
            self.activeTask = [client GET:@"artists"
                                    query:@{@"id" : @(collection.remoteID)}
                              cachePolicy:policy
                               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
                __strong typeof(weakSelf) self = weakSelf;
                if (!self || serial != self.requestSerial) {
                    return;
                }
                self.activeTask = nil;
                if (error != nil) {
                    completion(nil, error);
                    return;
                }
                NSArray<SpotifyTrack *> *tracks =
                    [self parseSongsFromArray:[SpotifyJSON dictionaryArrayForKey:@"hotSongs"
                                                                    inDictionary:response]];
                SpotifyPage<SpotifyTrack *> *page =
                    [[SpotifyPage alloc] initWithItems:tracks
                                                offset:0
                                                 total:(NSInteger)tracks.count
                                               hasMore:NO];
                completion(page, nil);
            }];
            break;
        }
        case SpotifyTrackRemoteTypeRadio: {
            self.activeTask = [client GET:@"dj/program"
                                    query:@{@"rid" : @(collection.remoteID),
                                            @"limit" : @(safeLimit),
                                            @"offset" : @(safeOffset)}
                              cachePolicy:policy
                               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
                __strong typeof(weakSelf) self = weakSelf;
                if (!self || serial != self.requestSerial) {
                    return;
                }
                self.activeTask = nil;
                if (error != nil) {
                    completion(nil, error);
                    return;
                }
                NSArray<NSDictionary<NSString *, id> *> *items =
                    [SpotifyJSON dictionaryArrayForKey:@"programs" inDictionary:response];
                NSMutableArray<SpotifyTrack *> *tracks =
                    [NSMutableArray arrayWithCapacity:items.count];
                for (NSDictionary<NSString *, id> *item in items) {
                    SpotifyTrack *track =
                        [SpotifyNetEaseMapper podcastEpisodeFromDictionary:item
                                                             fallbackRadio:collection];
                    if (track) {
                        [tracks addObject:track];
                    }
                }
                NSInteger total = [SpotifyJSON integerForKey:@"count"
                                                inDictionary:response
                                                defaultValue:safeOffset + (NSInteger)tracks.count];
                BOOL hasMore = [SpotifyJSON boolForKey:@"more"
                                          inDictionary:response
                                          defaultValue:(safeOffset + (NSInteger)tracks.count) < total];
                SpotifyPage<SpotifyTrack *> *page =
                    [[SpotifyPage alloc] initWithItems:tracks
                                                offset:safeOffset
                                                 total:total
                                               hasMore:hasMore];
                completion(page, nil);
            }];
            break;
        }
        case SpotifyTrackRemoteTypeSong:
        case SpotifyTrackRemoteTypePodcastEpisode: {
            SpotifyPage<SpotifyTrack *> *page =
                [[SpotifyPage alloc] initWithItems:@[collection]
                                            offset:0
                                             total:1
                                           hasMore:NO];
            completion(page, nil);
            break;
        }
        default:
            completion(nil, [self errorWithMessage:@"该内容没有可加载的远程歌曲"]);
            break;
    }
}

- (NSArray<SpotifyTrack *> *)parseSongsFromArray:(NSArray<NSDictionary<NSString *, id> *> *)songs {
    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:songs.count];
    for (NSDictionary<NSString *, id> *song in songs) {
        SpotifyTrack *track = [SpotifyNetEaseMapper songFromDictionary:song];
        if (track) {
            [tracks addObject:track];
        }
    }
    return [tracks copy];
}

- (NSError *)errorWithMessage:(NSString *)message {
    return [NSError errorWithDomain:SpotifyCollectionErrorDomain
                               code:-1
                           userInfo:@{NSLocalizedDescriptionKey : message}];
}

@end
