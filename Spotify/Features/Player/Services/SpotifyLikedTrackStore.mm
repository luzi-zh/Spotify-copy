//
//  SpotifyLikedTrackStore.mm
//  Spotify
//

#import "SpotifyLikedTrackStore.h"
#import "SpotifyDatabaseManager+Internal.h"

static NSString * const SpotifyLikedTracksTable = @"liked_tracks";
static NSString * const SpotifyLikedTracksLegacyDefaultsKey = @"SpotifyLikedTracks";
static NSString * const SpotifyLikedTracksMigratedDefaultsKey = @"SpotifyLikedTracksMigratedV1";

@interface SpotifyLegacyLikedItemDTO : NSObject <YYModel>
@property (nonatomic, assign) NSTimeInterval likedAt;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, id> *track;
@end

@implementation SpotifyLegacyLikedItemDTO
@end

@interface SpotifyLegacyLikedFileDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSArray<SpotifyLegacyLikedItemDTO *> *items;
@end

@implementation SpotifyLegacyLikedFileDTO
+ (NSDictionary<NSString *, id> *)modelContainerPropertyGenericClass {
    return @{@"items" : [SpotifyLegacyLikedItemDTO class]};
}
@end

@interface SpotifyLikedTrackRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *trackKey;
@property (nonatomic, assign) NSTimeInterval likedAt;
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
WCDB_PROPERTY(likedAt)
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
                      likedAt:(NSTimeInterval)likedAt;
- (SpotifyTrack *)toTrack;

@end

@implementation SpotifyLikedTrackRecord

WCDB_IMPLEMENTATION(SpotifyLikedTrackRecord)
WCDB_SYNTHESIZE(trackKey)
WCDB_SYNTHESIZE(likedAt)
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
WCDB_INDEX("_likedAt_index", likedAt)

+ (instancetype)recordWithKey:(NSString *)trackKey
                        track:(SpotifyTrack *)track
                      likedAt:(NSTimeInterval)likedAt {
    SpotifyLikedTrackRecord *record = [[SpotifyLikedTrackRecord alloc] init];
    record.trackKey = trackKey ?: @"";
    record.likedAt = likedAt;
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

@interface SpotifyLikedTrackEntry : NSObject

@property (nonatomic, copy) NSString *trackKey;
@property (nonatomic, strong) SpotifyTrack *track;
@property (nonatomic, assign) NSTimeInterval likedAt;

- (instancetype)initWithTrackKey:(NSString *)trackKey
                           track:(SpotifyTrack *)track
                         likedAt:(NSTimeInterval)likedAt;

@end

@implementation SpotifyLikedTrackEntry

- (instancetype)initWithTrackKey:(NSString *)trackKey
                           track:(SpotifyTrack *)track
                         likedAt:(NSTimeInterval)likedAt {
    self = [super init];
    if (self) {
        _trackKey = [trackKey copy];
        _track = track;
        _likedAt = likedAt;
    }
    return self;
}

@end

@interface SpotifyLikedTrackStore ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableArray<SpotifyLikedTrackEntry *> *entries;
@property (nonatomic, strong) NSMutableDictionary<NSString *, SpotifyLikedTrackEntry *> *entriesByKey;
@property (nonatomic, assign) NSTimeInterval maxLikedAt;

@end

@implementation SpotifyLikedTrackStore

+ (NSURL *)defaultStorageURL {
    return [NSURL fileURLWithPath:[SpotifyDatabaseManager defaultDatabasePath]
                     isDirectory:NO];
}

- (instancetype)init {
    return [self initWithStorageURL:[[self class] defaultStorageURL]
                       userDefaults:[NSUserDefaults standardUserDefaults]];
}

- (instancetype)initWithStorageURL:(NSURL *)storageURL
                      userDefaults:(NSUserDefaults *)userDefaults {
    self = [super init];
    if (self) {
        _defaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
        _entries = [NSMutableArray array];
        _entriesByKey = [NSMutableDictionary dictionary];
        _maxLikedAt = 0.0;

        NSURL *legacyJSONURL = nil;
        NSString *dbPath = nil;
        if (storageURL != nil) {
            if ([storageURL.pathExtension.lowercaseString isEqualToString:@"json"]) {
                legacyJSONURL = storageURL;
                dbPath = [[storageURL URLByDeletingPathExtension]
                    URLByAppendingPathExtension:@"db"].path;
            } else {
                dbPath = storageURL.path;
                if ([dbPath.stringByStandardizingPath
                        isEqualToString:[SpotifyDatabaseManager defaultDatabasePath].stringByStandardizingPath]) {
                    legacyJSONURL = [[NSURL fileURLWithPath:[dbPath stringByDeletingLastPathComponent]
                                                isDirectory:YES]
                        URLByAppendingPathComponent:@"liked_tracks.json" isDirectory:NO];
                }
            }
        } else {
            dbPath = [SpotifyDatabaseManager defaultDatabasePath];
        }

        _database = [SpotifyDatabaseManager databaseAtPath:dbPath];
        [_database createTable:SpotifyLikedTracksTable withClass:SpotifyLikedTrackRecord.class];

        [self loadFromDatabase];
        [self migrateLegacyJSONIfNeededAtURL:legacyJSONURL];
        [self migrateLegacyDefaultsIfNeeded];
    }
    return self;
}

- (NSUInteger)count {
    return self.entries.count;
}

- (NSArray<SpotifyTrack *> *)tracks {
    return [self tracksSortedByLikedDateAscending:NO];
}

- (NSArray<SpotifyTrack *> *)tracksSortedByLikedDateAscending:(BOOL)ascending {
    NSArray<SpotifyLikedTrackEntry *> *sorted =
        [self.entries sortedArrayUsingComparator:^NSComparisonResult(SpotifyLikedTrackEntry *first,
                                                                     SpotifyLikedTrackEntry *second) {
        if (first.likedAt < second.likedAt) {
            return ascending ? NSOrderedAscending : NSOrderedDescending;
        }
        if (first.likedAt > second.likedAt) {
            return ascending ? NSOrderedDescending : NSOrderedAscending;
        }
        return [first.trackKey compare:second.trackKey];
    }];

    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:sorted.count];
    for (SpotifyLikedTrackEntry *entry in sorted) {
        [tracks addObject:entry.track];
    }
    return [tracks copy];
}

- (nullable NSDate *)likedDateForTrack:(nullable SpotifyTrack *)track {
    if (track == nil) {
        return nil;
    }
    SpotifyLikedTrackEntry *entry = self.entriesByKey[[self keyForTrack:track]];
    if (entry == nil) {
        return nil;
    }
    return [NSDate dateWithTimeIntervalSince1970:entry.likedAt];
}

- (BOOL)containsTrack:(nullable SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    return self.entriesByKey[[self keyForTrack:track]] != nil;
}

- (BOOL)likeTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    NSString *key = [self keyForTrack:track];
    if (self.entriesByKey[key] != nil) {
        return NO;
    }

    NSTimeInterval likedAt = [self nextMonotonicTimestamp];
    SpotifyLikedTrackEntry *entry =
        [[SpotifyLikedTrackEntry alloc] initWithTrackKey:key track:track likedAt:likedAt];
    [self.entries insertObject:entry atIndex:0];
    self.entriesByKey[key] = entry;

    SpotifyLikedTrackRecord *record =
        [SpotifyLikedTrackRecord recordWithKey:key track:track likedAt:likedAt];
    [self.database insertOrReplaceObject:record intoTable:SpotifyLikedTracksTable];
    return YES;
}

- (BOOL)unlikeTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    NSString *key = [self keyForTrack:track];
    SpotifyLikedTrackEntry *entry = self.entriesByKey[key];
    if (entry == nil) {
        return NO;
    }
    [self.entries removeObject:entry];
    [self.entriesByKey removeObjectForKey:key];
    [self.database deleteFromTable:SpotifyLikedTracksTable
                             where:SpotifyLikedTrackRecord.trackKey == key];
    return YES;
}

- (BOOL)toggleTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    if ([self containsTrack:track]) {
        [self unlikeTrack:track];
        return NO;
    }
    [self likeTrack:track];
    return YES;
}

- (BOOL)clearAllTracks {
    if (self.entries.count == 0) {
        return NO;
    }
    [self.entries removeAllObjects];
    [self.entriesByKey removeAllObjects];
    [self.database deleteFromTable:SpotifyLikedTracksTable];
    return YES;
}

- (void)replaceWithAuthoritativeTracks:(NSArray<SpotifyTrack *> *)tracks {
    [self.entries removeAllObjects];
    [self.entriesByKey removeAllObjects];

    NSTimeInterval baseTime = MAX([[NSDate date] timeIntervalSince1970], self.maxLikedAt + 1.0);
    self.maxLikedAt = baseTime;

    NSMutableArray<SpotifyLikedTrackRecord *> *records =
        [NSMutableArray arrayWithCapacity:tracks.count];
    for (NSUInteger index = 0; index < tracks.count; index++) {
        SpotifyTrack *track = tracks[index];
        NSString *key = [self keyForTrack:track];
        if (self.entriesByKey[key] != nil) {
            continue;
        }
        NSTimeInterval likedAt = baseTime - ((NSTimeInterval)index * 0.001);
        SpotifyLikedTrackEntry *entry =
            [[SpotifyLikedTrackEntry alloc] initWithTrackKey:key track:track likedAt:likedAt];
        [self.entries addObject:entry];
        self.entriesByKey[key] = entry;
        [records addObject:[SpotifyLikedTrackRecord recordWithKey:key track:track likedAt:likedAt]];
    }

    [self.database runTransaction:^BOOL(WCTHandle *handle) {
        if (![handle deleteFromTable:SpotifyLikedTracksTable]) {
            return NO;
        }
        if (records.count > 0 &&
            ![handle insertOrReplaceObjects:records intoTable:SpotifyLikedTracksTable]) {
            return NO;
        }
        return YES;
    }];
}

#pragma mark - Database Load & Migration

- (void)loadFromDatabase {
    NSArray<SpotifyLikedTrackRecord *> *records =
        [self.database getObjectsOfClass:SpotifyLikedTrackRecord.class
                               fromTable:SpotifyLikedTracksTable
                                  orders:SpotifyLikedTrackRecord.likedAt.asOrder(WCTOrderedDescending)];
    for (SpotifyLikedTrackRecord *record in records) {
        SpotifyTrack *track = [record toTrack];
        if (track == nil || record.trackKey.length == 0) {
            continue;
        }
        if (self.entriesByKey[record.trackKey] != nil) {
            continue;
        }
        SpotifyLikedTrackEntry *entry =
            [[SpotifyLikedTrackEntry alloc] initWithTrackKey:record.trackKey
                                                       track:track
                                                     likedAt:record.likedAt];
        [self.entries addObject:entry];
        self.entriesByKey[record.trackKey] = entry;
        if (record.likedAt > self.maxLikedAt) {
            self.maxLikedAt = record.likedAt;
        }
    }
}

- (void)migrateLegacyJSONIfNeededAtURL:(nullable NSURL *)legacyJSONURL {
    if (legacyJSONURL == nil ||
        ![[NSFileManager defaultManager] fileExistsAtPath:legacyJSONURL.path]) {
        return;
    }

    NSData *data = [NSData dataWithContentsOfURL:legacyJSONURL];
    if (data.length > 0) {
        SpotifyLegacyLikedFileDTO *fileDTO = [SpotifyLegacyLikedFileDTO yy_modelWithJSON:data];
        if (fileDTO.items.count > 0) {
            NSMutableArray<SpotifyLikedTrackRecord *> *recordsToInsert = [NSMutableArray array];
            for (SpotifyLegacyLikedItemDTO *itemDTO in fileDTO.items) {
                if (![itemDTO isKindOfClass:[SpotifyLegacyLikedItemDTO class]]) {
                    continue;
                }
                SpotifyTrack *track = [SpotifyTrack trackFromDictionary:itemDTO.track];
                if (track == nil) {
                    continue;
                }
                NSString *key = [self keyForTrack:track];
                if (self.entriesByKey[key] != nil) {
                    continue;
                }
                NSTimeInterval likedAt = itemDTO.likedAt;
                SpotifyLikedTrackEntry *entry =
                    [[SpotifyLikedTrackEntry alloc] initWithTrackKey:key track:track likedAt:likedAt];
                [self.entries addObject:entry];
                self.entriesByKey[key] = entry;
                if (likedAt > self.maxLikedAt) {
                    self.maxLikedAt = likedAt;
                }
                [recordsToInsert addObject:
                    [SpotifyLikedTrackRecord recordWithKey:key track:track likedAt:likedAt]];
            }
            if (recordsToInsert.count > 0) {
                [self.database insertOrReplaceObjects:recordsToInsert
                                            intoTable:SpotifyLikedTracksTable];
            }
        }
    }
    [[NSFileManager defaultManager] removeItemAtURL:legacyJSONURL error:nil];
}

- (void)migrateLegacyDefaultsIfNeeded {
    if ([self.defaults boolForKey:SpotifyLikedTracksMigratedDefaultsKey]) {
        return;
    }

    NSArray *legacyPayload = [self.defaults arrayForKey:SpotifyLikedTracksLegacyDefaultsKey];
    if (![legacyPayload isKindOfClass:[NSArray class]] || legacyPayload.count == 0) {
        [self.defaults setBool:YES forKey:SpotifyLikedTracksMigratedDefaultsKey];
        return;
    }

    NSTimeInterval baseTime = [[NSDate date] timeIntervalSince1970];
    if (self.entries.count > 0) {
        NSTimeInterval earliestExisting = self.maxLikedAt;
        for (SpotifyLikedTrackEntry *entry in self.entries) {
            if (entry.likedAt < earliestExisting) {
                earliestExisting = entry.likedAt;
            }
        }
        baseTime = MIN(baseTime, earliestExisting - 1.0);
    }

    NSMutableArray<SpotifyLikedTrackRecord *> *records = [NSMutableArray array];
    for (NSUInteger index = 0; index < legacyPayload.count; index++) {
        id rawItem = legacyPayload[index];
        if (![rawItem isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        SpotifyTrack *track = [SpotifyTrack trackFromDictionary:rawItem];
        if (track == nil) {
            continue;
        }
        NSString *key = [self keyForTrack:track];
        if (self.entriesByKey[key] != nil) {
            continue;
        }
        NSTimeInterval likedAt = baseTime - ((NSTimeInterval)index * 0.001);
        SpotifyLikedTrackEntry *entry =
            [[SpotifyLikedTrackEntry alloc] initWithTrackKey:key track:track likedAt:likedAt];
        [self.entries addObject:entry];
        self.entriesByKey[key] = entry;
        if (likedAt > self.maxLikedAt) {
            self.maxLikedAt = likedAt;
        }
        [records addObject:[SpotifyLikedTrackRecord recordWithKey:key track:track likedAt:likedAt]];
    }

    BOOL persisted = records.count > 0
        ? [self.database insertOrReplaceObjects:records intoTable:SpotifyLikedTracksTable]
        : YES;
    if (persisted) {
        [self.defaults setBool:YES forKey:SpotifyLikedTracksMigratedDefaultsKey];
        [self.defaults removeObjectForKey:SpotifyLikedTracksLegacyDefaultsKey];
    }
}

#pragma mark - Helpers

- (NSTimeInterval)nextMonotonicTimestamp {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSTimeInterval next = now > self.maxLikedAt ? now : (self.maxLikedAt + 0.000001);
    self.maxLikedAt = next;
    return next;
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
