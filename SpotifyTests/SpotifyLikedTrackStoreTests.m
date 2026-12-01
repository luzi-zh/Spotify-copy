//
//  SpotifyLikedTrackStoreTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyLikedTrackStore.h"

@interface SpotifyLikedTrackStoreTests : XCTestCase

@property (nonatomic, copy) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSURL *storageDirectoryURL;
@property (nonatomic, strong) NSURL *storageFileURL;

@end

@implementation SpotifyLikedTrackStoreTests

- (void)setUp {
    [super setUp];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyLikedTrackStoreTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];

    self.storageDirectoryURL =
        [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES]
            URLByAppendingPathComponent:self.suiteName isDirectory:YES];
    self.storageFileURL =
        [self.storageDirectoryURL URLByAppendingPathComponent:@"liked_tracks.json"];
}

- (void)tearDown {
    [[NSFileManager defaultManager] removeItemAtURL:self.storageDirectoryURL error:nil];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.defaults = nil;
    self.suiteName = nil;
    self.storageDirectoryURL = nil;
    self.storageFileURL = nil;
    [super tearDown];
}

- (SpotifyTrack *)trackWithID:(long long)identifier {
    return [[SpotifyTrack alloc]
        initWithTitle:[NSString stringWithFormat:@"收藏歌曲 %lld", identifier]
               artist:@"测试艺人"
         artworkTitle:@"测试专辑"
    artworkURLString:nil
         paletteIndex:(NSInteger)(identifier % 10)
      durationSeconds:200
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:identifier
        remoteSongID:identifier
            itemCount:0];
}

- (void)test_like150Tracks_keepsFirstTrackAndPersistsAcrossReload {
    SpotifyLikedTrackStore *store =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    SpotifyTrack *firstTrack = [self trackWithID:1];
    SpotifyTrack *lastTrack = [self trackWithID:150];

    for (long long i = 1; i <= 150; i++) {
        XCTAssertTrue([store likeTrack:[self trackWithID:i]]);
    }

    XCTAssertEqual(store.count, 150);
    XCTAssertTrue([store containsTrack:firstTrack]);
    XCTAssertTrue([store containsTrack:lastTrack]);
    XCTAssertEqualObjects(store.tracks.firstObject, lastTrack);
    XCTAssertEqualObjects(store.tracks.lastObject, firstTrack);

    // Reload from disk to confirm full persistence beyond 100 tracks.
    SpotifyLikedTrackStore *reloaded =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    XCTAssertEqual(reloaded.count, 150);
    XCTAssertTrue([reloaded containsTrack:firstTrack]);
    XCTAssertEqualObjects(reloaded.tracks.lastObject, firstTrack);
    XCTAssertEqualObjects(reloaded.tracks.firstObject, lastTrack);
}

- (void)test_unlikeClearAndSortByLikedDate {
    SpotifyLikedTrackStore *store =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    SpotifyTrack *first = [self trackWithID:10];
    SpotifyTrack *second = [self trackWithID:20];
    SpotifyTrack *third = [self trackWithID:30];

    [store likeTrack:first];
    [store likeTrack:second];
    [store likeTrack:third];

    NSArray<SpotifyTrack *> *ascending = [store tracksSortedByLikedDateAscending:YES];
    NSArray<SpotifyTrack *> *descending = [store tracksSortedByLikedDateAscending:NO];
    XCTAssertEqualObjects(ascending, (@[first, second, third]));
    XCTAssertEqualObjects(descending, (@[third, second, first]));

    XCTAssertTrue([store unlikeTrack:second]);
    XCTAssertFalse([store unlikeTrack:second]);
    XCTAssertEqual(store.count, 2);
    XCTAssertFalse([store containsTrack:second]);

    XCTAssertTrue([store clearAllTracks]);
    XCTAssertFalse([store clearAllTracks]);
    XCTAssertEqual(store.count, 0);

    SpotifyLikedTrackStore *reloaded =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    XCTAssertEqual(reloaded.count, 0);
}

- (void)test_legacyDefaultsMigration_isIdempotentAcrossRepeatedLaunches {
    NSArray<NSDictionary<NSString *, id> *> *legacyPayload = @[
        @{
            @"title": @"旧收藏最新",
            @"artist": @"艺人 A",
            @"artworkTitle": @"专辑 A",
            @"artworkURLString": @"",
            @"paletteIndex": @1,
            @"durationSeconds": @195,
            @"remoteType": @(SpotifyTrackRemoteTypeSong),
            @"remoteID": @501,
            @"remoteSongID": @501,
            @"itemCount": @0
        },
        @{
            @"title": @"旧收藏较早",
            @"artist": @"艺人 B",
            @"artworkTitle": @"专辑 B",
            @"artworkURLString": @"",
            @"paletteIndex": @2,
            @"durationSeconds": @215,
            @"remoteType": @(SpotifyTrackRemoteTypeSong),
            @"remoteID": @502,
            @"remoteSongID": @502,
            @"itemCount": @0
        }
    ];
    [self.defaults setObject:legacyPayload forKey:@"SpotifyLikedTracks"];

    SpotifyLikedTrackStore *firstLaunch =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    XCTAssertEqual(firstLaunch.count, 2);
    XCTAssertEqual(firstLaunch.tracks.firstObject.remoteID, 501);
    XCTAssertEqual(firstLaunch.tracks.lastObject.remoteID, 502);
    XCTAssertNil([self.defaults arrayForKey:@"SpotifyLikedTracks"]);

    // Unlike one migrated track and re-seed legacy key to ensure repeated launch does NOT re-migrate.
    [firstLaunch unlikeTrack:firstLaunch.tracks.firstObject];
    [self.defaults setObject:legacyPayload forKey:@"SpotifyLikedTracks"];

    SpotifyLikedTrackStore *secondLaunch =
        [[SpotifyLikedTrackStore alloc] initWithStorageURL:self.storageFileURL
                                              userDefaults:self.defaults];
    XCTAssertEqual(secondLaunch.count, 1);
    XCTAssertEqual(secondLaunch.tracks.firstObject.remoteID, 502);
}

@end
