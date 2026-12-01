//
//  SpotifyHomeFeedService.m
//  Spotify
//

#import "SpotifyHomeFeedService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyHomeFeedModel.h"
#import "SpotifyJSON.h"
#import "SpotifyNetEaseMapper.h"

@interface SpotifyHomeFeedService ()

@property (nonatomic, strong) NSMutableArray<SpotifyAPITask *> *activeTasks;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifyHomeFeedService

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

- (void)fetchFeedWithCompletion:(SpotifyHomeFeedServiceCompletion)completion {
    [self fetchFeedBypassingCache:NO completion:completion];
}

- (void)fetchFeedBypassingCache:(BOOL)bypassCache
                     completion:(SpotifyHomeFeedServiceCompletion)completion {
    if (completion == nil) {
        return;
    }

    [self cancel];
    NSUInteger serial = self.requestSerial;

    SpotifyAPIClient *client = [SpotifyAPIClient sharedClient];
    SpotifyAPICachePolicy policy = bypassCache
        ? SpotifyAPICachePolicyReloadIgnoringCache
        : SpotifyAPICachePolicyMemoryThenNetwork;

    __block NSArray<SpotifyTrack *> *playlists = @[];
    __block NSArray<SpotifyTrack *> *newSongs = @[];
    __block NSArray<SpotifyTrack *> *podcastShows = @[];
    __block NSArray<SpotifyTrack *> *podcastEpisodes = @[];
    __block NSError *lastError = nil;
    __block NSInteger successfulRequests = 0;
    __block NSInteger remaining = 4;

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
        SpotifyHomeFeedModel *feed =
            [[SpotifyHomeFeedModel alloc] initWithPlaylists:playlists
                                                   newSongs:newSongs
                                               podcastShows:podcastShows
                                            podcastEpisodes:podcastEpisodes];
        completion(feed, nil);
    };

    void (^trackTask)(SpotifyAPITask *) = ^(SpotifyAPITask *task) {
        if (task != nil) {
            [self.activeTasks addObject:task];
        }
    };

    trackTask([client GET:@"top/playlist"
                    query:@{@"limit" : @12, @"order" : @"hot", @"cat" : @"全部"}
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
                [SpotifyJSON dictionaryArrayForKey:@"playlists" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                SpotifyTrack *track = [SpotifyNetEaseMapper playlistFromDictionary:item];
                if (track) {
                    [tracks addObject:track];
                }
            }
            playlists = [tracks copy];
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"personalized/newsong"
                    query:@{@"limit" : @10}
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
                [SpotifyJSON dictionaryArrayForKey:@"result" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                NSDictionary<NSString *, id> *song =
                    [SpotifyJSON dictionaryForKey:@"song" inDictionary:item];
                SpotifyTrack *track = song != nil
                    ? [SpotifyNetEaseMapper songFromDictionary:song]
                    : nil;
                NSString *picURL = [SpotifyJSON stringForKey:@"picUrl" inDictionary:item];
                if (track && track.artworkURLString.length == 0 && picURL.length > 0) {
                    track = [track trackBySettingArtworkURLString:picURL];
                }
                if (track) {
                    [tracks addObject:track];
                }
            }
            newSongs = [tracks copy];
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"dj/hot"
                    query:@{@"limit" : @6}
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
            podcastShows = [tracks copy];
        }
        finishIfDone();
    }]);

    trackTask([client GET:@"dj/program/toplist"
                    query:@{@"limit" : @8}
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
                [SpotifyJSON dictionaryArrayForKey:@"toplist" inDictionary:response];
            NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:items.count];
            for (NSDictionary<NSString *, id> *item in items) {
                NSDictionary<NSString *, id> *program =
                    [SpotifyJSON dictionaryForKey:@"program" inDictionary:item];
                SpotifyTrack *track = program != nil
                    ? [SpotifyNetEaseMapper podcastEpisodeFromDictionary:program
                                                           fallbackRadio:nil]
                    : nil;
                if (track) {
                    [tracks addObject:track];
                }
            }
            podcastEpisodes = [tracks copy];
        }
        finishIfDone();
    }]);
}

@end
