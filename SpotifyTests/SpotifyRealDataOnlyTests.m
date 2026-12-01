//
//  SpotifyRealDataOnlyTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyContentCopy.h"
#import "SpotifyDemoData.h"
#import "SpotifyFollowingStore.h"
#import "SpotifyHomeFeedModel.h"
#import "SpotifyLibraryModel.h"
#import "SpotifyMockAudioEngine.h"
#import "SpotifyNetEaseMapper.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyTrack.h"
#import "SpotifyUserPlaylistStore.h"

@interface SpotifyPlaybackManager (SpotifyRealDataTesting)

- (instancetype)initWithAudioEngine:(id<SpotifyAudioEngineProtocol>)audioEngine
                       userDefaults:(NSUserDefaults *)userDefaults;

@end

@interface SpotifyRealDataOnlyTests : XCTestCase

@property (nonatomic, copy) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;

@end

@implementation SpotifyRealDataOnlyTests

- (void)setUp {
    [super setUp];
    [SpotifyDemoData setDebugEnabledOverride:@NO];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyRealDataOnlyTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
}

- (void)tearDown {
    [SpotifyDemoData setDebugEnabledOverride:nil];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

- (SpotifyTrack *)remotePlaylistWithID:(long long)identifier title:(NSString *)title {
    return [[SpotifyTrack alloc] initWithTitle:title
                                        artist:@"网易云歌单"
                                  artworkTitle:title
                             artworkURLString:nil
                                  paletteIndex:1
                               durationSeconds:1
                                    remoteType:SpotifyTrackRemoteTypePlaylist
                                      remoteID:identifier
                                 remoteSongID:0
                                     itemCount:10];
}

- (void)test_demoDataDisabledByDefault_homeAndLibraryHaveNoFakeEntries {
    SpotifyHomeFeedModel *home = [[SpotifyHomeFeedModel alloc] init];
    XCTAssertNil(home.featuredMix);
    XCTAssertNil(home.featuredPodcast);
    XCTAssertNil(home.featuredNewRelease);
    XCTAssertEqual(home.madeForYouTracks.count, 0);
    XCTAssertEqual(home.recentTracks.count, 0);
    XCTAssertEqual(home.podcastShows.count, 0);
    XCTAssertEqual(home.podcastEpisodes.count, 0);
    XCTAssertEqual(home.freshReleaseTracks.count, 0);
    for (SpotifyHomeCategory *category in home.sceneCategories) {
        XCTAssertNil(category.collection);
        XCTAssertTrue(category.searchKeyword.length > 0);
    }

    SpotifyLibraryModel *library = [[SpotifyLibraryModel alloc] init];
    XCTAssertEqual(library.libraryGroups.count, 4);
    for (NSArray<SpotifyTrack *> *group in library.libraryGroups) {
        XCTAssertEqual(group.count, 0);
    }
}

- (void)test_demoDataEnabled_marksAllDemoTracksWithDemoFlag {
    [SpotifyDemoData setDebugEnabledOverride:@YES];

    SpotifyHomeFeedModel *home = [[SpotifyHomeFeedModel alloc] init];
    XCTAssertNotNil(home.featuredMix);
    XCTAssertTrue(home.featuredMix.isDemo);
    XCTAssertTrue(home.madeForYouTracks.count > 0);
    for (SpotifyTrack *track in home.madeForYouTracks) {
        XCTAssertTrue(track.isDemo);
    }
    NSArray<SpotifyTrack *> *demoCollectionTracks =
        [SpotifyDemoData tracksForCollection:home.featuredMix];
    XCTAssertTrue(demoCollectionTracks.count > 0);
    for (SpotifyTrack *track in demoCollectionTracks) {
        XCTAssertTrue(track.isDemo);
    }

    SpotifyLibraryModel *library = [[SpotifyLibraryModel alloc] init];
    for (NSArray<SpotifyTrack *> *group in library.libraryGroups) {
        XCTAssertTrue(group.count > 0);
        for (SpotifyTrack *track in group) {
            XCTAssertTrue(track.isDemo);
        }
    }
}

- (void)test_homeFeedModel_doesNotDuplicateDataAcrossSections {
    SpotifyTrack *p1 = [self remotePlaylistWithID:101 title:@"歌单 1"];
    SpotifyTrack *p2 = [self remotePlaylistWithID:102 title:@"歌单 2"];
    SpotifyTrack *p3 = [self remotePlaylistWithID:103 title:@"歌单 3"];

    SpotifyHomeFeedModel *home =
        [[SpotifyHomeFeedModel alloc] initWithPlaylists:@[p1, p2, p3]
                                               newSongs:@[]
                                           podcastShows:@[]
                                        podcastEpisodes:@[]];

    XCTAssertEqualObjects(home.featuredMix, p1);
    XCTAssertEqualObjects(home.madeForYouTracks, (@[p2, p3]));
    XCTAssertFalse([home.madeForYouTracks containsObject:p1]);
    XCTAssertFalse([home.shortcutTracks containsObject:p1]);
    XCTAssertFalse([home.shortcutTracks containsObject:p2]);
}

- (void)test_userPlaylistStore_assignsStableUUIDAndEmptyPlaylistStaysEmpty {
    SpotifyUserPlaylistStore *store =
        [[SpotifyUserPlaylistStore alloc] initWithUserDefaults:self.defaults];
    SpotifyTrack *created = [store addPlaylistNamed:@"我的新歌单"];

    XCTAssertNotNil(created);
    XCTAssertTrue(created.localIdentifier.length > 0);
    XCTAssertEqual(created.itemCount, 0);
    XCTAssertEqual([store tracksForPlaylistWithIdentifier:created.localIdentifier].count, 0);

    SpotifyTrack *song = [[SpotifyTrack alloc] initWithTitle:@"晴天"
                                                      artist:@"周杰伦"
                                                artworkTitle:@"晴天"
                                           artworkURLString:nil
                                                paletteIndex:2
                                             durationSeconds:269
                                                  remoteType:SpotifyTrackRemoteTypeSong
                                                    remoteID:186016
                                               remoteSongID:186016
                                                   itemCount:0];
    XCTAssertTrue([store addTrack:song toPlaylistWithIdentifier:created.localIdentifier]);

    SpotifyUserPlaylistStore *reloaded =
        [[SpotifyUserPlaylistStore alloc] initWithUserDefaults:self.defaults];
    NSArray<SpotifyTrack *> *persistedTracks =
        [reloaded tracksForPlaylistWithIdentifier:created.localIdentifier];
    XCTAssertEqual(persistedTracks.count, 1);
    XCTAssertEqualObjects(persistedTracks.firstObject, song);
}

- (void)test_stableIdentifier_distinguishesSameTitleTracksByID {
    SpotifyTrack *firstRemote = [self remotePlaylistWithID:201 title:@"同名歌单"];
    SpotifyTrack *secondRemote = [self remotePlaylistWithID:202 title:@"同名歌单"];
    XCTAssertNotEqualObjects(firstRemote, secondRemote);
    XCTAssertNotEqualObjects(firstRemote.stableIdentifier, secondRemote.stableIdentifier);

    SpotifyTrack *firstLocal = [[SpotifyTrack alloc] initWithTitle:@"同名歌单"
                                                            artist:@"由你创建"
                                                      artworkTitle:@"同名歌单"
                                                 artworkURLString:nil
                                                      paletteIndex:0
                                                   durationSeconds:0
                                                        remoteType:SpotifyTrackRemoteTypeNone
                                                          remoteID:0
                                                     remoteSongID:0
                                                         itemCount:0
                                                   localIdentifier:@"local-id-1"
                                                           albumID:0
                                                        albumTitle:nil
                                                              demo:NO];
    SpotifyTrack *secondLocal = [[SpotifyTrack alloc] initWithTitle:@"同名歌单"
                                                             artist:@"由你创建"
                                                       artworkTitle:@"同名歌单"
                                                  artworkURLString:nil
                                                       paletteIndex:0
                                                    durationSeconds:0
                                                         remoteType:SpotifyTrackRemoteTypeNone
                                                           remoteID:0
                                                      remoteSongID:0
                                                          itemCount:0
                                                    localIdentifier:@"local-id-2"
                                                            albumID:0
                                                         albumTitle:nil
                                                               demo:NO];
    XCTAssertNotEqualObjects(firstLocal, secondLocal);
    XCTAssertNotEqualObjects(firstLocal.stableIdentifier, secondLocal.stableIdentifier);
}

- (void)test_netEaseMapper_parsesAlbumIDAndTitleForSongs {
    NSDictionary<NSString *, id> *songJSON = @{
        @"id": @186016,
        @"name": @"晴天",
        @"dt": @269000,
        @"ar": @[@{@"id": @6452, @"name": @"周杰伦"}],
        @"al": @{@"id": @18905, @"name": @"叶惠美", @"picUrl": @"http://example.com/cover.jpg"}
    };
    SpotifyTrack *song = [SpotifyNetEaseMapper songFromDictionary:songJSON];

    XCTAssertNotNil(song);
    XCTAssertEqual(song.remoteID, 186016);
    XCTAssertEqual(song.albumID, 18905);
    XCTAssertEqualObjects(song.albumTitle, @"叶惠美");
    XCTAssertEqualObjects(song.artworkURLString, @"https://example.com/cover.jpg");
}

- (void)test_followingStore_hasZeroArtistsByDefaultWhenNotLoggedIn {
    SpotifyFollowingStore *store = [[SpotifyFollowingStore alloc] init];
    XCTAssertEqual(store.artists.count, 0);
    XCTAssertEqual(store.followedCount, 0);
}

- (void)test_playbackManager_applyRemoteLikedTracksUpdatesAuthoritativeSource {
    SpotifyMockAudioEngine *engine = [[SpotifyMockAudioEngine alloc] init];
    SpotifyPlaybackManager *manager =
        [[SpotifyPlaybackManager alloc] initWithAudioEngine:engine
                                               userDefaults:self.defaults];
    XCTAssertEqual(manager.likedTracksSource, SpotifyLikedTracksSourceLocal);
    XCTAssertEqualObjects(manager.likedTracksSourceDescription, SpotifyCopyLikedSourceLocal);

    SpotifyTrack *remoteSong = [[SpotifyTrack alloc] initWithTitle:@"云端喜欢歌曲"
                                                            artist:@"测试歌手"
                                                      artworkTitle:@"测试"
                                                 artworkURLString:nil
                                                      paletteIndex:0
                                                   durationSeconds:200
                                                        remoteType:SpotifyTrackRemoteTypeSong
                                                          remoteID:9001
                                                     remoteSongID:9001
                                                         itemCount:0];
    [manager applyRemoteLikedTracks:@[remoteSong]];

    XCTAssertEqual(manager.likedTracksSource, SpotifyLikedTracksSourceCloud);
    XCTAssertEqualObjects(manager.likedTracksSourceDescription, SpotifyCopyLikedSourceCloud);
    XCTAssertEqual(manager.likedTracks.count, 1);
    XCTAssertEqualObjects(manager.likedTracks.firstObject, remoteSong);

    [manager resetLikedTracksSourceToLocal];
    XCTAssertEqual(manager.likedTracksSource, SpotifyLikedTracksSourceLocal);
}

@end
