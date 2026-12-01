//
//  SpotifyRecentTrackStore.mm
//  Spotify
//

#import "SpotifyRecentTrackStore.h"
#import "SpotifyDatabaseManager+Internal.h"

static NSString * const SpotifyRecentTracksTable = @"recent_tracks";
static NSString * const SpotifyRecentTracksDefaultsKey = @"SpotifyRecentTracks";
static const NSInteger SpotifyRecentTrackLimit = 12;

@interface SpotifyRecentTrackRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *trackKey;
@property (nonatomic, assign) NSTimeInterval playedAt;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *artist;
@property (nonatomic, copy) NSString *artworkTitle;
@property (nonatomic, copy, nullable) NSString *artworkURLString;
@property (nonatomic, assign) NSInteger paletteIndex;
@property (nonatomic, assign) NSInteger durationSeconds;
@property (nonatomic, assign) NSInteger remoteType;
@property (nonatomic, assign) long long remoteID;
@property (nonatomic, assign) long long remoteSongID;
@property (nonatomic, assign) NSInteger itemCount;
@property (nonatomic, copy, nullable) NSString *localIdentifier;
@property (nonatomic, assign) long long albumID;
@property (nonatomic, copy, nullable) NSString *albumTitle;

WCDB_PROPERTY(trackKey)
WCDB_PROPERTY(playedAt)
WCDB_PROPERTY(title)
WCDB_PROPERTY(artist)
WCDB_PROPERTY(artworkTitle)
WCDB_PROPERTY(artworkURLString)
WCDB_PROPERTY(paletteIndex)
WCDB_PROPERTY(durationSeconds)
WCDB_PROPERTY(remoteType)
WCDB_PROPERTY(remoteID)
WCDB_PROPERTY(remoteSongID)
WCDB_PROPERTY(itemCount)
WCDB_PROPERTY(localIdentifier)
WCDB_PROPERTY(albumID)
WCDB_PROPERTY(albumTitle)

+ (instancetype)recordWithKey:(NSString *)trackKey
                        track:(SpotifyTrack *)track
                     playedAt:(NSTimeInterval)playedAt;
- (SpotifyTrack *)toTrack;

@end

@implementation SpotifyRecentTrackRecord

WCDB_IMPLEMENTATION(SpotifyRecentTrackRecord)
WCDB_SYNTHESIZE(trackKey)
WCDB_SYNTHESIZE(playedAt)
WCDB_SYNTHESIZE(title)
WCDB_SYNTHESIZE(artist)
WCDB_SYNTHESIZE(artworkTitle)
WCDB_SYNTHESIZE(artworkURLString)
WCDB_SYNTHESIZE(paletteIndex)
WCDB_SYNTHESIZE(durationSeconds)
WCDB_SYNTHESIZE(remoteType)
WCDB_SYNTHESIZE(remoteID)
WCDB_SYNTHESIZE(remoteSongID)
WCDB_SYNTHESIZE(itemCount)
WCDB_SYNTHESIZE(localIdentifier)
WCDB_SYNTHESIZE(albumID)
WCDB_SYNTHESIZE(albumTitle)

WCDB_PRIMARY(trackKey)
WCDB_INDEX("_playedAt_index", playedAt)

+ (instancetype)recordWithKey:(NSString *)trackKey
                        track:(SpotifyTrack *)track
                     playedAt:(NSTimeInterval)playedAt {
    SpotifyRecentTrackRecord *record = [[SpotifyRecentTrackRecord alloc] init];
    record.trackKey = trackKey ?: @"";
    record.playedAt = playedAt;
    record.title = track.title ?: @"";
    record.artist = track.artist ?: @"";
    record.artworkTitle = track.artworkTitle ?: (track.title ?: @"");
    record.artworkURLString = track.artworkURLString;
    record.paletteIndex = track.paletteIndex;
    record.durationSeconds = track.durationSeconds;
    record.remoteType = (NSInteger)track.remoteType;
    record.remoteID = track.remoteID;
    record.remoteSongID = track.remoteSongID;
    record.itemCount = track.itemCount;
    record.localIdentifier = track.localIdentifier;
    record.albumID = track.albumID;
    record.albumTitle = track.albumTitle;
    return record;
}

- (SpotifyTrack *)toTrack {
    return [[SpotifyTrack alloc]
        initWithTitle:self.title ?: @""
               artist:self.artist ?: @""
         artworkTitle:self.artworkTitle.length > 0 ? self.artworkTitle : (self.title ?: @"")
    artworkURLString:self.artworkURLString.length > 0 ? self.artworkURLString : nil
         paletteIndex:self.paletteIndex
      durationSeconds:MAX(1, self.durationSeconds)
           remoteType:(SpotifyTrackRemoteType)self.remoteType
             remoteID:self.remoteID
        remoteSongID:self.remoteSongID
            itemCount:self.itemCount
      localIdentifier:self.localIdentifier.length > 0 ? self.localIdentifier : nil
              albumID:self.albumID
           albumTitle:self.albumTitle.length > 0 ? self.albumTitle : nil
                 demo:NO];
}

@end

@interface SpotifyRecentTrackStore ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableArray<SpotifyTrack *> *storedTracks;
@property (nonatomic, assign) NSTimeInterval maxPlayedAt;

@end

@implementation SpotifyRecentTrackStore

- (instancetype)init {
    return [self initWithDatabasePath:[SpotifyDatabaseManager defaultDatabasePath]
                         userDefaults:[NSUserDefaults standardUserDefaults]];
}

- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults {
    self = [super init];
    if (self) {
        _defaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
        _database = [SpotifyDatabaseManager databaseAtPath:databasePath];
        [_database createTable:SpotifyRecentTracksTable
                     withClass:SpotifyRecentTrackRecord.class];
        _storedTracks = [NSMutableArray array];
        _maxPlayedAt = 0.0;

        [self loadFromDatabase];
        [self migrateLegacyDefaultsIfNeeded];
    }
    return self;
}

- (NSArray<SpotifyTrack *> *)tracks {
    return [self.storedTracks copy];
}

- (void)recordTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return;
    }
    NSString *key = [self keyForTrack:track];
    NSUInteger existingIndex = NSNotFound;
    for (NSUInteger index = 0; index < self.storedTracks.count; index++) {
        if ([[self keyForTrack:self.storedTracks[index]] isEqualToString:key]) {
            existingIndex = index;
            break;
        }
    }
    if (existingIndex != NSNotFound) {
        [self.storedTracks removeObjectAtIndex:existingIndex];
    }
    [self.storedTracks insertObject:track atIndex:0];

    NSMutableArray<NSString *> *evictedKeys = [NSMutableArray array];
    while ((NSInteger)self.storedTracks.count > SpotifyRecentTrackLimit) {
        SpotifyTrack *removed = self.storedTracks.lastObject;
        if (removed != nil) {
            [evictedKeys addObject:[self keyForTrack:removed]];
        }
        [self.storedTracks removeLastObject];
    }

    NSTimeInterval playedAt = [self nextMonotonicTimestamp];
    SpotifyRecentTrackRecord *record =
        [SpotifyRecentTrackRecord recordWithKey:key track:track playedAt:playedAt];

    [self.database runTransaction:^BOOL(WCTHandle *handle) {
        if (![handle insertOrReplaceObject:record intoTable:SpotifyRecentTracksTable]) {
            return NO;
        }
        for (NSString *evictedKey in evictedKeys) {
            [handle deleteFromTable:SpotifyRecentTracksTable
                              where:SpotifyRecentTrackRecord.trackKey == evictedKey];
        }
        return YES;
    }];
}

#pragma mark - Private

- (NSTimeInterval)nextMonotonicTimestamp {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSTimeInterval next = now > self.maxPlayedAt ? now : (self.maxPlayedAt + 0.000001);
    self.maxPlayedAt = next;
    return next;
}

- (void)loadFromDatabase {
    NSArray<SpotifyRecentTrackRecord *> *records =
        [self.database getObjectsOfClass:SpotifyRecentTrackRecord.class
                               fromTable:SpotifyRecentTracksTable
                                  orders:SpotifyRecentTrackRecord.playedAt.asOrder(WCTOrderedDescending)
                                   limit:SpotifyRecentTrackLimit];
    for (SpotifyRecentTrackRecord *record in records) {
        SpotifyTrack *track = [record toTrack];
        if (track != nil) {
            [self.storedTracks addObject:track];
            if (record.playedAt > self.maxPlayedAt) {
                self.maxPlayedAt = record.playedAt;
            }
        }
    }
}

- (void)migrateLegacyDefaultsIfNeeded {
    NSArray *payload = [self.defaults arrayForKey:SpotifyRecentTracksDefaultsKey];
    if (![payload isKindOfClass:[NSArray class]] || payload.count == 0) {
        return;
    }

    NSTimeInterval baseTime = [[NSDate date] timeIntervalSince1970];
    NSMutableSet<NSString *> *seenKeys = [NSMutableSet set];
    for (SpotifyTrack *existing in self.storedTracks) {
        [seenKeys addObject:[self keyForTrack:existing]];
    }

    NSMutableArray<SpotifyRecentTrackRecord *> *records = [NSMutableArray array];
    for (NSUInteger index = 0; index < payload.count; index++) {
        if ((NSInteger)self.storedTracks.count >= SpotifyRecentTrackLimit) {
            break;
        }
        SpotifyTrack *track = [SpotifyTrack trackFromDictionary:payload[index]];
        if (track == nil) {
            continue;
        }
        NSString *key = [self keyForTrack:track];
        if ([seenKeys containsObject:key]) {
            continue;
        }
        [seenKeys addObject:key];
        [self.storedTracks addObject:track];

        NSTimeInterval playedAt = baseTime - ((NSTimeInterval)index * 0.001);
        if (playedAt > self.maxPlayedAt) {
            self.maxPlayedAt = playedAt;
        }
        [records addObject:[SpotifyRecentTrackRecord recordWithKey:key track:track playedAt:playedAt]];
    }

    if (records.count > 0) {
        [self.database insertOrReplaceObjects:records intoTable:SpotifyRecentTracksTable];
    }
    [self.defaults removeObjectForKey:SpotifyRecentTracksDefaultsKey];
}

- (NSString *)keyForTrack:(SpotifyTrack *)track {
    if (track.remoteType != SpotifyTrackRemoteTypeNone && track.remoteID != 0) {
        return [NSString stringWithFormat:@"%ld|%lld",
                (long)track.remoteType, track.remoteID];
    }
    return [NSString stringWithFormat:@"%@|%@|%ld",
            track.title ?: @"",
            track.artist ?: @"",
            (long)track.durationSeconds];
}

@end
