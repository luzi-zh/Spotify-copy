//
//  SpotifyLikedSyncService.m
//  Spotify
//

#import "SpotifyLikedSyncService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifyPlaybackManager.h"

static const NSUInteger SpotifySongDetailBatchSize = 100;

@interface SpotifyLikedSyncService ()

@property (nonatomic, strong) NSMutableArray<SpotifyAPITask *> *activeTasks;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifyLikedSyncService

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

- (void)syncLikedTracksForUserID:(long long)userID
                      completion:(nullable SpotifyLikedSyncCompletion)completion {
    [self cancel];
    if (userID <= 0) {
        [[SpotifyPlaybackManager sharedManager] resetLikedTracksSourceToLocal];
        if (completion) {
            completion(nil, nil);
        }
        return;
    }

    NSUInteger serial = self.requestSerial;
    __weak typeof(self) weakSelf = self;
    SpotifyAPITask *task = [[SpotifyAPIClient sharedClient]
        GET:@"likelist"
      query:@{@"uid" : @(userID)}
cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.requestSerial) {
            return;
        }
        if (error != nil) {
            if (completion) {
                completion(nil, error);
            }
            return;
        }
        NSArray<id> *rawIDs = [SpotifyJSON arrayForKey:@"ids" inDictionary:response];
        if (rawIDs.count == 0) {
            [[SpotifyPlaybackManager sharedManager] applyRemoteLikedTracks:@[]];
            if (completion) {
                completion(@[], nil);
            }
            return;
        }

        NSMutableArray<NSString *> *idStrings = [NSMutableArray arrayWithCapacity:rawIDs.count];
        for (id rawID in rawIDs) {
            if ([rawID respondsToSelector:@selector(longLongValue)]) {
                long long songID = [rawID longLongValue];
                if (songID > 0) {
                    [idStrings addObject:[NSString stringWithFormat:@"%lld", songID]];
                }
            }
        }
        if (idStrings.count == 0) {
            [[SpotifyPlaybackManager sharedManager] applyRemoteLikedTracks:@[]];
            if (completion) {
                completion(@[], nil);
            }
            return;
        }

        [self fetchSongDetailsForIDs:idStrings serial:serial completion:completion];
    }];
    if (task != nil) {
        [self.activeTasks addObject:task];
    }
}

- (void)fetchSongDetailsForIDs:(NSArray<NSString *> *)idStrings
                        serial:(NSUInteger)serial
                    completion:(nullable SpotifyLikedSyncCompletion)completion {
    SpotifyAPIClient *client = [SpotifyAPIClient sharedClient];
    NSUInteger batchCount = (idStrings.count + SpotifySongDetailBatchSize - 1) / SpotifySongDetailBatchSize;
    NSMutableArray<NSArray<SpotifyTrack *> *> *batchResults =
        [NSMutableArray arrayWithCapacity:batchCount];
    for (NSUInteger i = 0; i < batchCount; i++) {
        [batchResults addObject:@[]];
    }

    __block NSError *lastError = nil;
    __block NSInteger successfulBatches = 0;
    __block NSInteger remaining = (NSInteger)batchCount;

    __weak typeof(self) weakSelf = self;
    for (NSUInteger batchIndex = 0; batchIndex < batchCount; batchIndex++) {
        NSUInteger location = batchIndex * SpotifySongDetailBatchSize;
        NSUInteger length = MIN(SpotifySongDetailBatchSize, idStrings.count - location);
        NSArray<NSString *> *chunk =
            [idStrings subarrayWithRange:NSMakeRange(location, length)];
        NSString *joinedIDs = [chunk componentsJoinedByString:@","];

        SpotifyAPITask *task = [client GET:@"song/detail"
                                     query:@{@"ids" : joinedIDs}
                               cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
                                completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
            __strong typeof(weakSelf) self = weakSelf;
            if (!self || serial != self.requestSerial) {
                return;
            }
            if (error != nil) {
                lastError = error;
            } else {
                successfulBatches++;
                NSArray<NSDictionary<NSString *, id> *> *songs =
                    [SpotifyJSON dictionaryArrayForKey:@"songs" inDictionary:response];
                NSMutableArray<SpotifyTrack *> *parsed = [NSMutableArray arrayWithCapacity:songs.count];
                for (NSDictionary<NSString *, id> *item in songs) {
                    SpotifyTrack *track = [SpotifyNetEaseMapper songFromDictionary:item];
                    if (track != nil) {
                        [parsed addObject:track];
                    }
                }
                batchResults[batchIndex] = [parsed copy];
            }
            remaining -= 1;
            if (remaining > 0) {
                return;
            }
            [self.activeTasks removeAllObjects];
            if (successfulBatches == 0) {
                if (completion) {
                    completion(nil, lastError);
                }
                return;
            }
            NSMutableArray<SpotifyTrack *> *merged = [NSMutableArray array];
            for (NSArray<SpotifyTrack *> *chunkTracks in batchResults) {
                [merged addObjectsFromArray:chunkTracks];
            }
            [[SpotifyPlaybackManager sharedManager] applyRemoteLikedTracks:merged];
            if (completion) {
                completion([merged copy], nil);
            }
        }];
        if (task != nil) {
            [self.activeTasks addObject:task];
        }
    }
}

@end
