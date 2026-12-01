//
//  SpotifyUserPlaylistStore.mm
//  Spotify
//

#import "SpotifyUserPlaylistStore.h"
#import "SpotifyDatabaseManager+Internal.h"

NSNotificationName const SpotifyUserPlaylistsDidChangeNotification =
    @"SpotifyUserPlaylistsDidChangeNotification";

static NSString * const SpotifyUserPlaylistsTable = @"user_playlists";
static NSString * const SpotifyUserPlaylistTracksTable = @"user_playlist_tracks";
static NSString * const SpotifyUserPlaylistsDefaultsKey = @"SpotifyUserPlaylists";
static NSString * const SpotifyUserPlaylistDBScopeKey = @"SpotifyUserPlaylistStoreDBPath";
static NSString * const SpotifyUserPlaylistIDPrefix = @"spotify.user.playlist.";

@interface SpotifyUserPlaylistRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *artworkTitle;
@property (nonatomic, assign) NSInteger paletteIndex;
@property (nonatomic, assign) NSTimeInterval createdAt;

WCDB_PROPERTY(identifier)
WCDB_PROPERTY(title)
WCDB_PROPERTY(artworkTitle)
WCDB_PROPERTY(paletteIndex)
WCDB_PROPERTY(createdAt)

@end

@implementation SpotifyUserPlaylistRecord

WCDB_IMPLEMENTATION(SpotifyUserPlaylistRecord)
WCDB_SYNTHESIZE(identifier)
WCDB_SYNTHESIZE(title)
WCDB_SYNTHESIZE(artworkTitle)
WCDB_SYNTHESIZE(paletteIndex)
WCDB_SYNTHESIZE(createdAt)

WCDB_PRIMARY(identifier)
WCDB_INDEX("_createdAt_index", createdAt)

@end

@interface SpotifyUserPlaylistTrackRecord : NSObject <WCTTableCoding>

@property (nonatomic, assign) long long recordID;
@property (nonatomic, copy) NSString *playlistIdentifier;
@property (nonatomic, copy) NSString *trackKey;
@property (nonatomic, assign) NSInteger position;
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

WCDB_PROPERTY(recordID)
WCDB_PROPERTY(playlistIdentifier)
WCDB_PROPERTY(trackKey)
WCDB_PROPERTY(position)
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

+ (instancetype)recordWithPlaylistIdentifier:(NSString *)playlistIdentifier
                                       track:(SpotifyTrack *)track
                                    position:(NSInteger)position;
- (SpotifyTrack *)toTrack;

@end

@implementation SpotifyUserPlaylistTrackRecord

WCDB_IMPLEMENTATION(SpotifyUserPlaylistTrackRecord)
WCDB_SYNTHESIZE(recordID)
WCDB_SYNTHESIZE(playlistIdentifier)
WCDB_SYNTHESIZE(trackKey)
WCDB_SYNTHESIZE(position)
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

WCDB_PRIMARY_AUTO_INCREMENT(recordID)
WCDB_INDEX("_playlist_index", playlistIdentifier)

+ (instancetype)recordWithPlaylistIdentifier:(NSString *)playlistIdentifier
                                       track:(SpotifyTrack *)track
                                    position:(NSInteger)position {
    SpotifyUserPlaylistTrackRecord *record = [[SpotifyUserPlaylistTrackRecord alloc] init];
    record.isAutoIncrement = YES;
    record.playlistIdentifier = playlistIdentifier ?: @"";
    record.trackKey = track.stableIdentifier ?: @"";
    record.position = position;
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

@interface SpotifyUserPlaylistStore ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableArray<SpotifyTrack *> *storedPlaylists;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray<SpotifyTrack *> *> *tracksByPlaylistID;
@property (nonatomic, copy, readwrite) NSArray<SpotifyTrack *> *remotePlaylists;
@property (nonatomic, assign) NSTimeInterval maxCreatedAt;

@end

@implementation SpotifyUserPlaylistStore

+ (instancetype)sharedStore {
    static SpotifyUserPlaylistStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (instancetype)init {
    return [self initWithUserDefaults:[NSUserDefaults standardUserDefaults]];
}

- (instancetype)initWithUserDefaults:(NSUserDefaults *)userDefaults {
    NSUserDefaults *resolvedDefaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
    NSString *databasePath =
        [SpotifyDatabaseManager databasePathForUserDefaults:resolvedDefaults
                                                   scopeKey:SpotifyUserPlaylistDBScopeKey];
    return [self initWithDatabasePath:databasePath userDefaults:resolvedDefaults];
}

- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults {
    self = [super init];
    if (self) {
        _defaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
        _database = [SpotifyDatabaseManager databaseAtPath:databasePath];
        [_database createTable:SpotifyUserPlaylistsTable
                     withClass:SpotifyUserPlaylistRecord.class];
        [_database createTable:SpotifyUserPlaylistTracksTable
                     withClass:SpotifyUserPlaylistTrackRecord.class];
        _tracksByPlaylistID = [NSMutableDictionary dictionary];
        _storedPlaylists = [NSMutableArray array];
        _remotePlaylists = @[];
        _maxCreatedAt = 0.0;

        [self loadFromDatabase];
        [self migrateLegacyDefaultsIfNeeded];
    }
    return self;
}

- (NSArray<SpotifyTrack *> *)playlists {
    return [self.storedPlaylists copy];
}

- (NSInteger)totalUserPlaylistCount {
    return (NSInteger)(self.storedPlaylists.count + self.remotePlaylists.count);
}

- (SpotifyTrack *)addPlaylistNamed:(NSString *)name {
    NSString *trimmed =
        [name stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return nil;
    }

    NSString *identifier =
        [SpotifyUserPlaylistIDPrefix stringByAppendingString:NSUUID.UUID.UUIDString];
    NSInteger paletteIndex = (NSInteger)(self.storedPlaylists.count % 10);
    NSTimeInterval createdAt = [self nextMonotonicTimestamp];

    SpotifyTrack *playlist = [[SpotifyTrack alloc]
        initWithTitle:trimmed
               artist:@"由你创建"
         artworkTitle:trimmed
    artworkURLString:nil
         paletteIndex:paletteIndex
      durationSeconds:0
           remoteType:SpotifyTrackRemoteTypeNone
             remoteID:0
        remoteSongID:0
            itemCount:0
      localIdentifier:identifier
              albumID:0
           albumTitle:nil
                 demo:NO];
    [self.storedPlaylists insertObject:playlist atIndex:0];
    self.tracksByPlaylistID[identifier] = [NSMutableArray array];

    SpotifyUserPlaylistRecord *record = [[SpotifyUserPlaylistRecord alloc] init];
    record.identifier = identifier;
    record.title = trimmed;
    record.artworkTitle = trimmed;
    record.paletteIndex = paletteIndex;
    record.createdAt = createdAt;
    [self.database insertOrReplaceObject:record intoTable:SpotifyUserPlaylistsTable];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyUserPlaylistsDidChangeNotification
                      object:self];
    return playlist;
}

- (nullable SpotifyTrack *)playlistWithIdentifier:(NSString *)identifier {
    if (identifier.length == 0) {
        return nil;
    }
    for (SpotifyTrack *playlist in self.storedPlaylists) {
        if ([playlist.localIdentifier isEqualToString:identifier]) {
            return playlist;
        }
    }
    return nil;
}

- (NSArray<SpotifyTrack *> *)tracksForPlaylistWithIdentifier:(NSString *)identifier {
    if (identifier.length == 0) {
        return @[];
    }
    NSArray<SpotifyTrack *> *tracks = self.tracksByPlaylistID[identifier];
    return tracks ? [tracks copy] : @[];
}

- (BOOL)addTrack:(SpotifyTrack *)track toPlaylistWithIdentifier:(NSString *)identifier {
    if (track == nil || identifier.length == 0) {
        return NO;
    }
    NSMutableArray<SpotifyTrack *> *tracks = self.tracksByPlaylistID[identifier];
    if (tracks == nil) {
        return NO;
    }
    if ([tracks containsObject:track]) {
        return NO;
    }
    NSInteger position = (NSInteger)tracks.count;
    [tracks addObject:track];
    [self updateItemCountForPlaylistWithIdentifier:identifier];

    SpotifyUserPlaylistTrackRecord *record =
        [SpotifyUserPlaylistTrackRecord recordWithPlaylistIdentifier:identifier
                                                               track:track
                                                            position:position];
    [self.database insertObject:record intoTable:SpotifyUserPlaylistTracksTable];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyUserPlaylistsDidChangeNotification
                      object:self];
    return YES;
}

- (BOOL)removeTrack:(SpotifyTrack *)track fromPlaylistWithIdentifier:(NSString *)identifier {
    if (track == nil || identifier.length == 0) {
        return NO;
    }
    NSMutableArray<SpotifyTrack *> *tracks = self.tracksByPlaylistID[identifier];
    NSUInteger index = tracks ? [tracks indexOfObject:track] : NSNotFound;
    if (index == NSNotFound) {
        return NO;
    }
    [tracks removeObjectAtIndex:index];
    [self updateItemCountForPlaylistWithIdentifier:identifier];

    [self.database deleteFromTable:SpotifyUserPlaylistTracksTable
                             where:SpotifyUserPlaylistTrackRecord.playlistIdentifier == identifier &&
                                   SpotifyUserPlaylistTrackRecord.trackKey == track.stableIdentifier];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyUserPlaylistsDidChangeNotification
                      object:self];
    return YES;
}

- (void)updateRemotePlaylists:(NSArray<SpotifyTrack *> *)remotePlaylists {
    NSArray<SpotifyTrack *> *next = remotePlaylists ? [remotePlaylists copy] : @[];
    if ([self.remotePlaylists isEqualToArray:next]) {
        return;
    }
    self.remotePlaylists = next;
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyUserPlaylistsDidChangeNotification
                      object:self];
}

#pragma mark - Private

- (NSTimeInterval)nextMonotonicTimestamp {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSTimeInterval next = now > self.maxCreatedAt ? now : (self.maxCreatedAt + 0.000001);
    self.maxCreatedAt = next;
    return next;
}

- (void)updateItemCountForPlaylistWithIdentifier:(NSString *)identifier {
    for (NSUInteger index = 0; index < self.storedPlaylists.count; index++) {
        SpotifyTrack *existing = self.storedPlaylists[index];
        if ([existing.localIdentifier isEqualToString:identifier]) {
            NSInteger count = (NSInteger)self.tracksByPlaylistID[identifier].count;
            self.storedPlaylists[index] = [[SpotifyTrack alloc]
                initWithTitle:existing.title
                       artist:existing.artist
                 artworkTitle:existing.artworkTitle
            artworkURLString:existing.artworkURLString
                 paletteIndex:existing.paletteIndex
              durationSeconds:0
                   remoteType:SpotifyTrackRemoteTypeNone
                     remoteID:0
                remoteSongID:0
                    itemCount:count
              localIdentifier:existing.localIdentifier
                      albumID:0
                   albumTitle:nil
                         demo:NO];
            break;
        }
    }
}

- (void)loadFromDatabase {
    NSArray<SpotifyUserPlaylistRecord *> *playlistRecords =
        [self.database getObjectsOfClass:SpotifyUserPlaylistRecord.class
                               fromTable:SpotifyUserPlaylistsTable
                                  orders:SpotifyUserPlaylistRecord.createdAt.asOrder(WCTOrderedDescending)];

    NSArray<SpotifyUserPlaylistTrackRecord *> *trackRecords =
        [self.database getObjectsOfClass:SpotifyUserPlaylistTrackRecord.class
                               fromTable:SpotifyUserPlaylistTracksTable
                                  orders:{
                                      SpotifyUserPlaylistTrackRecord.position.asOrder(WCTOrderedAscending),
                                      SpotifyUserPlaylistTrackRecord.recordID.asOrder(WCTOrderedAscending)
                                  }];

    for (SpotifyUserPlaylistTrackRecord *trackRecord in trackRecords) {
        if (trackRecord.playlistIdentifier.length == 0) {
            continue;
        }
        SpotifyTrack *track = [trackRecord toTrack];
        if (track == nil) {
            continue;
        }
        NSMutableArray<SpotifyTrack *> *tracks =
            self.tracksByPlaylistID[trackRecord.playlistIdentifier];
        if (tracks == nil) {
            tracks = [NSMutableArray array];
            self.tracksByPlaylistID[trackRecord.playlistIdentifier] = tracks;
        }
        [tracks addObject:track];
    }

    for (SpotifyUserPlaylistRecord *record in playlistRecords) {
        if (record.identifier.length == 0 || record.title.length == 0) {
            continue;
        }
        if (record.createdAt > self.maxCreatedAt) {
            self.maxCreatedAt = record.createdAt;
        }
        NSMutableArray<SpotifyTrack *> *tracks = self.tracksByPlaylistID[record.identifier];
        if (tracks == nil) {
            tracks = [NSMutableArray array];
            self.tracksByPlaylistID[record.identifier] = tracks;
        }
        SpotifyTrack *playlist = [[SpotifyTrack alloc]
            initWithTitle:record.title
                   artist:@"由你创建"
             artworkTitle:record.artworkTitle.length > 0 ? record.artworkTitle : record.title
        artworkURLString:nil
             paletteIndex:record.paletteIndex
          durationSeconds:0
               remoteType:SpotifyTrackRemoteTypeNone
                 remoteID:0
            remoteSongID:0
                itemCount:(NSInteger)tracks.count
          localIdentifier:record.identifier
                  albumID:0
               albumTitle:nil
                     demo:NO];
        [self.storedPlaylists addObject:playlist];
    }
}

- (void)migrateLegacyDefaultsIfNeeded {
    NSArray *payload = [self.defaults arrayForKey:SpotifyUserPlaylistsDefaultsKey];
    if (![payload isKindOfClass:[NSArray class]] || payload.count == 0) {
        return;
    }

    NSTimeInterval baseTime = [[NSDate date] timeIntervalSince1970];
    NSMutableArray<SpotifyUserPlaylistRecord *> *playlistRecords = [NSMutableArray array];
    NSMutableArray<SpotifyUserPlaylistTrackRecord *> *trackRecords = [NSMutableArray array];

    for (NSUInteger playlistIndex = 0; playlistIndex < payload.count; playlistIndex++) {
        id item = payload[playlistIndex];
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *dictionary = item;
        NSString *title = dictionary[@"title"];
        NSString *artworkTitle = dictionary[@"artworkTitle"];
        NSNumber *paletteIndex = dictionary[@"paletteIndex"];
        if (![title isKindOfClass:[NSString class]] || title.length == 0) {
            continue;
        }
        NSString *identifier = dictionary[@"id"];
        if (![identifier isKindOfClass:[NSString class]] || identifier.length == 0) {
            identifier =
                [SpotifyUserPlaylistIDPrefix stringByAppendingString:NSUUID.UUID.UUIDString];
        }
        if (self.tracksByPlaylistID[identifier] != nil) {
            continue;
        }

        NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray array];
        NSArray *rawTracks = dictionary[@"tracks"];
        if ([rawTracks isKindOfClass:[NSArray class]]) {
            for (id rawTrack in rawTracks) {
                SpotifyTrack *parsedTrack = [SpotifyTrack trackFromDictionary:rawTrack];
                if (parsedTrack != nil) {
                    [trackRecords addObject:
                        [SpotifyUserPlaylistTrackRecord recordWithPlaylistIdentifier:identifier
                                                                               track:parsedTrack
                                                                            position:(NSInteger)tracks.count]];
                    [tracks addObject:parsedTrack];
                }
            }
        }
        self.tracksByPlaylistID[identifier] = tracks;

        NSTimeInterval createdAt = baseTime - ((NSTimeInterval)playlistIndex * 0.001);
        if (createdAt > self.maxCreatedAt) {
            self.maxCreatedAt = createdAt;
        }
        NSInteger resolvedPalette =
            [paletteIndex isKindOfClass:[NSNumber class]] ? paletteIndex.integerValue : 0;
        NSString *resolvedArtworkTitle =
            ([artworkTitle isKindOfClass:[NSString class]] && artworkTitle.length > 0)
                ? artworkTitle : title;

        SpotifyUserPlaylistRecord *record = [[SpotifyUserPlaylistRecord alloc] init];
        record.identifier = identifier;
        record.title = title;
        record.artworkTitle = resolvedArtworkTitle;
        record.paletteIndex = resolvedPalette;
        record.createdAt = createdAt;
        [playlistRecords addObject:record];

        SpotifyTrack *playlist = [[SpotifyTrack alloc]
            initWithTitle:title
                   artist:@"由你创建"
             artworkTitle:resolvedArtworkTitle
        artworkURLString:nil
             paletteIndex:resolvedPalette
          durationSeconds:0
               remoteType:SpotifyTrackRemoteTypeNone
                 remoteID:0
            remoteSongID:0
                itemCount:(NSInteger)tracks.count
          localIdentifier:identifier
                  albumID:0
               albumTitle:nil
                     demo:NO];
        [self.storedPlaylists addObject:playlist];
    }

    BOOL migrated = [self.database runTransaction:^BOOL(WCTHandle *handle) {
        if (playlistRecords.count > 0 &&
            ![handle insertOrReplaceObjects:playlistRecords intoTable:SpotifyUserPlaylistsTable]) {
            return NO;
        }
        if (trackRecords.count > 0 &&
            ![handle insertObjects:trackRecords intoTable:SpotifyUserPlaylistTracksTable]) {
            return NO;
        }
        return YES;
    }];
    if (migrated) {
        [self.defaults removeObjectForKey:SpotifyUserPlaylistsDefaultsKey];
    }
}

@end
