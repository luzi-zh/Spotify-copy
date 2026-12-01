//
//  SpotifyThirdPartyMigrationTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyLocalAccount.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifyRecentTrackStore.h"
#import "SpotifySearchHistoryStore.h"
#import "SpotifyTrack.h"

@interface SpotifyThirdPartyMigrationTests : XCTestCase

@property (nonatomic, copy) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, copy) NSString *tempDirectory;

@end

@implementation SpotifyThirdPartyMigrationTests

- (void)setUp {
    [super setUp];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyThirdPartyMigrationTests.%@",
                                   NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.tempDirectory = [NSTemporaryDirectory()
        stringByAppendingPathComponent:self.suiteName];
    [[NSFileManager defaultManager] createDirectoryAtPath:self.tempDirectory
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:nil];
}

- (void)tearDown {
    [[NSFileManager defaultManager] removeItemAtPath:self.tempDirectory error:nil];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.tempDirectory = nil;
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

#pragma mark - YYModel Serialization

- (void)test_spotifyTrack_YYModelRoundTripAndValidation {
    SpotifyTrack *original = [[SpotifyTrack alloc]
        initWithTitle:@"七里香"
               artist:@"周杰伦"
         artworkTitle:@"七里香"
    artworkURLString:@"https://p1.music.126.net/cover.jpg"
         paletteIndex:4
      durationSeconds:299
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:185809
         remoteSongID:185809
            itemCount:0
      localIdentifier:nil
              albumID:18903
           albumTitle:@"七里香"
                 demo:NO];

    NSDictionary<NSString *, id> *dict = [original toDictionary];
    XCTAssertEqualObjects(dict[@"title"], @"七里香");
    XCTAssertNil(dict[@"playable"]);
    XCTAssertNil(dict[@"stableIdentifier"]);

    SpotifyTrack *decoded = [SpotifyTrack trackFromDictionary:dict];
    XCTAssertEqualObjects(decoded, original);
    XCTAssertEqualObjects(decoded.albumTitle, @"七里香");
    XCTAssertEqual(decoded.albumID, 18903);
    XCTAssertEqual(decoded.durationSeconds, 299);

    XCTAssertNil([SpotifyTrack trackFromDictionary:@{@"artist" : @"NoTitle"}]);
    XCTAssertNil([SpotifyTrack trackFromDictionary:@{@"title" : @"NoArtist"}]);
}

- (void)test_localAccount_YYModelRoundTripAndValidation {
    SpotifyLocalAccount *account =
        [[SpotifyLocalAccount alloc] initWithPhone:@"13900139000"
                                          nickname:@"听歌用户"
                                      passwordSalt:@"salt-abc"
                                      passwordHash:@"hash-xyz"
                                         createdAt:100.0
                                       lastLoginAt:200.0];
    NSDictionary<NSString *, id> *dict = [account dictionaryRepresentation];
    SpotifyLocalAccount *decoded = [SpotifyLocalAccount accountFromDictionary:dict];
    XCTAssertNotNil(decoded);
    XCTAssertEqualObjects(decoded.phone, @"13900139000");
    XCTAssertEqualObjects(decoded.nickname, @"听歌用户");
    XCTAssertEqualWithAccuracy(decoded.createdAt, 100.0, 0.001);
    XCTAssertEqualWithAccuracy(decoded.lastLoginAt, 200.0, 0.001);

    XCTAssertNil([SpotifyLocalAccount accountFromDictionary:@{@"phone" : @"139"}]);
}

- (void)test_netEaseMapper_YYModelMapsPlaylistAlbumArtistAndProgram {
    SpotifyTrack *playlist = [SpotifyNetEaseMapper playlistFromDictionary:@{
        @"id" : @3001,
        @"name" : @"华语精选",
        @"trackCount" : @45,
        @"tags" : @[@"流行", @"全部", @"怀旧"],
        @"coverImgUrl" : @"http://p1.music.126.net/pl.jpg",
        @"creator" : @{@"nickname" : @"音乐编辑"}
    }];
    XCTAssertNotNil(playlist);
    XCTAssertEqual(playlist.remoteType, SpotifyTrackRemoteTypePlaylist);
    XCTAssertEqualObjects(playlist.artist, @"流行 · 怀旧");
    XCTAssertEqualObjects(playlist.artworkURLString, @"https://p1.music.126.net/pl.jpg");

    SpotifyTrack *episode = [SpotifyNetEaseMapper podcastEpisodeFromDictionary:@{
        @"id" : @8001,
        @"name" : @"第 1 期",
        @"duration" : @180000,
        @"coverUrl" : @"http://p1.music.126.net/ep.jpg",
        @"mainSong" : @{@"id" : @9001},
        @"radio" : @{@"name" : @"深夜电台"}
    } fallbackRadio:nil];
    XCTAssertNotNil(episode);
    XCTAssertEqual(episode.remoteType, SpotifyTrackRemoteTypePodcastEpisode);
    XCTAssertEqual(episode.remoteSongID, 9001);
    XCTAssertEqual(episode.durationSeconds, 180);
    XCTAssertEqualObjects(episode.artist, @"深夜电台");
}

#pragma mark - WCDB Persistence

- (void)test_searchHistoryStore_WCDBDeduplicatesCapsAt6AndPersists {
    NSString *dbPath = [self.tempDirectory stringByAppendingPathComponent:@"history.db"];
    SpotifySearchHistoryStore *store =
        [[SpotifySearchHistoryStore alloc] initWithDatabasePath:dbPath
                                                   userDefaults:self.defaults];

    NSArray<NSString *> *inputs = @[@"A", @"b", @"C", @"d", @"e", @"f", @"g", @"B"];
    for (NSString *q in inputs) {
        [store addQuery:q];
    }

    NSArray<NSString *> *expected = @[@"B", @"g", @"f", @"e", @"d", @"C"];
    XCTAssertEqualObjects(store.queries, expected);

    SpotifySearchHistoryStore *reloaded =
        [[SpotifySearchHistoryStore alloc] initWithDatabasePath:dbPath
                                                   userDefaults:self.defaults];
    XCTAssertEqualObjects(reloaded.queries, expected);

    [reloaded clear];
    SpotifySearchHistoryStore *afterClear =
        [[SpotifySearchHistoryStore alloc] initWithDatabasePath:dbPath
                                                   userDefaults:self.defaults];
    XCTAssertEqual(afterClear.queries.count, 0);
}

- (void)test_recentTrackStore_WCDBPromotesDuplicatesCapsAt12AndPersists {
    NSString *dbPath = [self.tempDirectory stringByAppendingPathComponent:@"recent.db"];
    SpotifyRecentTrackStore *store =
        [[SpotifyRecentTrackStore alloc] initWithDatabasePath:dbPath
                                                 userDefaults:self.defaults];

    for (long long i = 1; i <= 15; i++) {
        SpotifyTrack *track = [[SpotifyTrack alloc]
            initWithTitle:[NSString stringWithFormat:@"Song %lld", i]
                   artist:@"Artist"
             artworkTitle:@"Art"
        artworkURLString:nil
             paletteIndex:0
          durationSeconds:200
               remoteType:SpotifyTrackRemoteTypeSong
                 remoteID:i
             remoteSongID:i
                itemCount:0];
        [store recordTrack:track];
    }
    XCTAssertEqual(store.tracks.count, 12);
    XCTAssertEqual(store.tracks.firstObject.remoteID, 15);
    XCTAssertEqual(store.tracks.lastObject.remoteID, 4);

    SpotifyTrack *replayed = [[SpotifyTrack alloc] initWithTitle:@"Song 5"
                                                          artist:@"Artist"
                                                    artworkTitle:@"Art"
                                                artworkURLString:nil
                                                    paletteIndex:0
                                                 durationSeconds:200
                                                      remoteType:SpotifyTrackRemoteTypeSong
                                                        remoteID:5
                                                    remoteSongID:5
                                                       itemCount:0];
    [store recordTrack:replayed];

    SpotifyRecentTrackStore *reloaded =
        [[SpotifyRecentTrackStore alloc] initWithDatabasePath:dbPath
                                                 userDefaults:self.defaults];
    XCTAssertEqual(reloaded.tracks.count, 12);
    XCTAssertEqual(reloaded.tracks.firstObject.remoteID, 5);
}

@end
