//
//  SpotifyLibraryService.m
//  Spotify
//

#import "SpotifyLibraryService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyLibraryModel.h"
#import "SpotifyLikedSyncService.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifySessionManager.h"
#import "SpotifyUserPlaylistStore.h"

@interface SpotifyLibraryService ()

@property (nonatomic, strong) SpotifyLikedSyncService *likedSyncService;
@property (nonatomic, strong) NSMutableArray<SpotifyAPITask *> *activeTasks;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifyLibraryService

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
    [self.likedSyncService cancel];
}

- (void)fetchLibraryWithCompletion:(SpotifyLibraryServiceCompletion)completion {
    [self fetchLibraryBypassingCache:NO completion:completion];
}

- (void)fetchLibraryBypassingCache:(BOOL)bypassCache
                        completion:(SpotifyLibraryServiceCompletion)completion {
    if (completion == nil) {
        return;
    }

    [self cancel];
    NSUInteger serial = self.requestSerial;

    SpotifyAPIClient *client = [SpotifyAPIClient sharedClient];
    SpotifyAPICachePolicy policy = bypassCache
        ? SpotifyAPICachePolicyReloadIgnoringCache
        : SpotifyAPICachePolicyMemoryThenNetwork;
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    BOOL hasRemoteAccount = session.hasRemoteAccount;
    BOOL usesPersonalPlaylists = hasRemoteAccount;

    __block NSArray<SpotifyTrack *> *playlists = @[];
    __block NSArray<SpotifyTrack *> *artists = @[];
    __block NSArray<SpotifyTrack *> *albums = @[];
    __block NSArray<SpotifyTrack *> *podcasts = @[];
    __block NSError *lastError = nil;
    __block NSInteger successfulRequests = 0;
    __block NSInteger remaining = 4;

    if (hasRemoteAccount) {
        if (!self.likedSyncService) {
            self.likedSyncService = [[SpotifyLikedSyncService alloc] init];
        }
        [self.likedSyncService syncLikedTracksForUserID:session.remoteUserID completion:nil];
    } else {
        [[SpotifyPlaybackManager sharedManager] resetLikedTracksSourceToLocal];
        [[SpotifyUserPlaylistStore sharedStore] updateRemotePlaylists:@[]];
    }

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
        SpotifyLibraryModel *model =
            [[SpotifyLibraryModel alloc] initWithPlaylists:playlists
                                                   artists:artists
                                                    albums:albums
                                                  podcasts:podcasts];
        completion(model, nil);
    };

    void (^trackTask)(SpotifyAPITask *) = ^(SpotifyAPITask *task) {
        if (task != nil) {
            [self.activeTasks addObject:task];
        }
    };

    NSString *playlistPath =
        usesPersonalPlaylists ? @"user/playlist" : @"top/playlist";
    NSDictionary<NSString *, id> *playlistQuery = usesPersonalPlaylists
        ? @{@"uid" : @(session.remoteUserID), @"limit" : @50, @"offset" : @0}
        : @{@"limit" : @16, @"offset" : @0,
            @"order" : @"hot", @"cat" : @"全部"};
    trackTask([client GET:playlistPath
                    query:playlistQuery
              cachePolicy:policy
               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        if (error) {
            lastError = error;
        } else {
            successfulRequests++;
            NSArray<NSDictionary<NSString *, id> *> *items =
                [SpotifyJSON dictionaryArrayForKey:usesPersonalPlaylists ? @"playlist" : @"playlists"
                                      inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                if (usesPersonalPlaylists &&
                    [SpotifyJSON integerForKey:@"specialType" inDictionary:item defaultValue:0] == 5) {
                    continue;
                }
                SpotifyTrack *track = [SpotifyNetEaseMapper playlistFromDictionary:item];
                if (track) {
                    [tracks addObject:track];
                }
            }
            playlists = [tracks copy];
            if (usesPersonalPlaylists) {
                [[SpotifyUserPlaylistStore sharedStore] updateRemotePlaylists:playlists];
            }
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"top/artists"
                    query:@{@"limit" : @16, @"offset" : @0}
              cachePolicy:policy
               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        if (error) {
            lastError = error;
        } else {
            successfulRequests++;
            NSArray<NSDictionary<NSString *, id> *> *items =
                [SpotifyJSON dictionaryArrayForKey:@"artists" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                SpotifyTrack *track = [SpotifyNetEaseMapper artistFromDictionary:item];
                if (track) {
                    [tracks addObject:track];
                }
            }
            artists = [tracks copy];
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"album/new"
                    query:@{@"limit" : @16, @"area" : @"ALL"}
              cachePolicy:policy
               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        if (error) {
            lastError = error;
        } else {
            successfulRequests++;
            NSArray<NSDictionary<NSString *, id> *> *items =
                [SpotifyJSON dictionaryArrayForKey:@"albums" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                SpotifyTrack *track = [SpotifyNetEaseMapper albumFromDictionary:item];
                if (track) {
                    [tracks addObject:track];
                }
            }
            albums = [tracks copy];
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"dj/hot"
                    query:@{@"limit" : @16}
              cachePolicy:policy
               completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        if (error) {
            lastError = error;
        } else {
            successfulRequests++;
            NSArray<NSDictionary<NSString *, id> *> *items =
                [SpotifyJSON dictionaryArrayForKey:@"djRadios" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                SpotifyTrack *track = [SpotifyNetEaseMapper radioFromDictionary:item];
                if (track) {
                    [tracks addObject:track];
                }
            }
            podcasts = [tracks copy];
        }
        finishIfDone();
    }]);
}

- (void)fetchPlaylistsWithOffset:(NSInteger)offset
                           limit:(NSInteger)limit
                     bypassCache:(BOOL)bypassCache
                      completion:(SpotifyLibraryPageCompletion)completion {
    if (completion == nil) {
        return;
    }
    NSInteger safeOffset = MAX(0, offset);
    NSInteger safeLimit = MAX(1, limit);
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    BOOL usesPersonalPlaylists = session.hasRemoteAccount;
    NSString *path = usesPersonalPlaylists ? @"user/playlist" : @"top/playlist";
    NSDictionary<NSString *, id> *query = usesPersonalPlaylists
        ? @{@"uid" : @(session.remoteUserID), @"limit" : @(safeLimit), @"offset" : @(safeOffset)}
        : @{@"limit" : @(safeLimit), @"offset" : @(safeOffset), @"order" : @"hot", @"cat" : @"全部"};
    SpotifyAPICachePolicy policy = bypassCache
        ? SpotifyAPICachePolicyReloadIgnoringCache
        : SpotifyAPICachePolicyMemoryThenNetwork;

    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *task = nil;
    task = [[SpotifyAPIClient sharedClient]
        GET:path
      query:query
cachePolicy:policy
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (task != nil) {
            [self.activeTasks removeObject:task];
        }
        if (error != nil) {
            completion(nil, error);
            return;
        }
        NSArray<NSDictionary<NSString *, id> *> *items =
            [SpotifyJSON dictionaryArrayForKey:usesPersonalPlaylists ? @"playlist" : @"playlists"
                                  inDictionary:response];
        NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
        for (NSDictionary<NSString *, id> *item in items) {
            if (usesPersonalPlaylists &&
                [SpotifyJSON integerForKey:@"specialType" inDictionary:item defaultValue:0] == 5) {
                continue;
            }
            SpotifyTrack *track = [SpotifyNetEaseMapper playlistFromDictionary:item];
            if (track) {
                [tracks addObject:track];
            }
        }
        NSInteger total = [SpotifyJSON integerForKey:@"total"
                                        inDictionary:response
                                        defaultValue:safeOffset + (NSInteger)tracks.count];
        BOOL hasMore = [SpotifyJSON boolForKey:@"more"
                                  inDictionary:response
                                  defaultValue:(safeOffset + (NSInteger)items.count) < total];
        SpotifyPage<SpotifyTrack *> *page =
            [[SpotifyPage alloc] initWithItems:tracks
                                        offset:safeOffset
                                         total:total
                                       hasMore:hasMore];
        completion(page, nil);
    }];
    if (task != nil) {
        [self.activeTasks addObject:task];
    }
}

@end
