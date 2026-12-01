//
//  SpotifyFollowingStore.m
//  Spotify
//

#import "SpotifyFollowingStore.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyDemoData.h"
#import "SpotifyJSON.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifySessionManager.h"

NSNotificationName const SpotifyFollowingDidChangeNotification =
    @"SpotifyFollowingDidChangeNotification";

@interface SpotifyFollowingStore ()

@property (nonatomic, strong) NSMutableArray<SpotifyTrack *> *storedArtists;
@property (nonatomic, strong) NSMutableSet<NSString *> *followedStableIDs;
@property (nonatomic, strong, nullable) SpotifyAPITask *refreshTask;

@end

@implementation SpotifyFollowingStore

+ (instancetype)sharedStore {
    static SpotifyFollowingStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _storedArtists = [NSMutableArray array];
        _followedStableIDs = [NSMutableSet set];
        if ([SpotifyDemoData isEnabled]) {
            NSArray<SpotifyTrack *> *demoArtists = [SpotifyDemoData followingArtists];
            [_storedArtists addObjectsFromArray:demoArtists];
            for (SpotifyTrack *artist in demoArtists) {
                [_followedStableIDs addObject:artist.stableIdentifier];
            }
        }
        [[NSNotificationCenter defaultCenter]
            addObserver:self
               selector:@selector(sessionDidChange:)
                   name:SpotifySessionDidChangeNotification
                 object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)sessionDidChange:(NSNotification *)notification {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    if (!session.hasRemoteAccount) {
        [self clearLocalState];
        return;
    }
    [self refreshFromRemoteWithCompletion:nil];
}

- (NSArray<SpotifyTrack *> *)artists {
    return [self.storedArtists copy];
}

- (NSInteger)followedCount {
    return (NSInteger)self.followedStableIDs.count;
}

- (BOOL)isArtistFollowed:(SpotifyTrack *)artist {
    if (artist == nil) {
        return NO;
    }
    return [self.followedStableIDs containsObject:artist.stableIdentifier];
}

- (BOOL)toggleArtistFollowed:(SpotifyTrack *)artist {
    if (artist == nil) {
        return NO;
    }
    NSString *stableID = artist.stableIdentifier;
    BOOL followed;
    if ([self.followedStableIDs containsObject:stableID]) {
        [self.followedStableIDs removeObject:stableID];
        followed = NO;
    } else {
        [self.followedStableIDs addObject:stableID];
        if (![self.storedArtists containsObject:artist]) {
            [self.storedArtists insertObject:artist atIndex:0];
        }
        followed = YES;
    }

    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    if (session.hasRemoteAccount &&
        artist.remoteType == SpotifyTrackRemoteTypeArtist &&
        artist.remoteID > 0) {
        [[SpotifyAPIClient sharedClient]
            POST:@"artist/sub"
            body:@{@"id" : @(artist.remoteID), @"t" : followed ? @1 : @0}
      completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
            (void)response;
            (void)error;
        }];
    }

    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyFollowingDidChangeNotification
                      object:self];
    return followed;
}

- (void)refreshFromRemoteWithCompletion:(nullable SpotifyFollowingRefreshCompletion)completion {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    if (!session.hasRemoteAccount) {
        if ([SpotifyDemoData isEnabled]) {
            [self.storedArtists setArray:[SpotifyDemoData followingArtists]];
            [self.followedStableIDs removeAllObjects];
            for (SpotifyTrack *artist in self.storedArtists) {
                [self.followedStableIDs addObject:artist.stableIdentifier];
            }
            [[NSNotificationCenter defaultCenter]
                postNotificationName:SpotifyFollowingDidChangeNotification
                              object:self];
            if (completion) {
                completion(self.artists, nil);
            }
            return;
        }
        [self clearLocalState];
        if (completion) {
            completion(@[], nil);
        }
        return;
    }

    [self.refreshTask cancel];
    __weak typeof(self) weakSelf = self;
    self.refreshTask = [[SpotifyAPIClient sharedClient]
        GET:@"artist/sublist"
      query:@{@"limit" : @100, @"offset" : @0}
cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.refreshTask = nil;
        if (error != nil) {
            if (completion) {
                completion(nil, error);
            }
            return;
        }
        NSArray<NSDictionary<NSString *, id> *> *items =
            [SpotifyJSON dictionaryArrayForKey:@"data" inDictionary:response];
        NSMutableArray<SpotifyTrack *> *parsed = [NSMutableArray arrayWithCapacity:items.count];
        NSMutableSet<NSString *> *ids = [NSMutableSet set];
        for (NSDictionary<NSString *, id> *item in items) {
            SpotifyTrack *artist = [SpotifyNetEaseMapper artistFromDictionary:item];
            if (artist != nil && ![ids containsObject:artist.stableIdentifier]) {
                [parsed addObject:artist];
                [ids addObject:artist.stableIdentifier];
            }
        }
        self.storedArtists = parsed;
        self.followedStableIDs = ids;
        [[NSNotificationCenter defaultCenter]
            postNotificationName:SpotifyFollowingDidChangeNotification
                          object:self];
        if (completion) {
            completion([parsed copy], nil);
        }
    }];
}

- (void)clearLocalState {
    if (self.storedArtists.count == 0 && self.followedStableIDs.count == 0) {
        return;
    }
    [self.storedArtists removeAllObjects];
    [self.followedStableIDs removeAllObjects];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyFollowingDidChangeNotification
                      object:self];
}

@end
