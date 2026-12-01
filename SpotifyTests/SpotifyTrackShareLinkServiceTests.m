//
//  SpotifyTrackShareLinkServiceTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyTrackShareLinkService.h"

@interface SpotifyTrackShareLinkServiceTests : XCTestCase
@end

@implementation SpotifyTrackShareLinkServiceTests

- (SpotifyTrack *)trackWithRemoteType:(SpotifyTrackRemoteType)remoteType
                           identifier:(long long)identifier
                          remoteSongID:(long long)remoteSongID {
    return [[SpotifyTrack alloc]
        initWithTitle:@"测试曲目"
               artist:@"测试艺人"
         artworkTitle:@"测试"
    artworkURLString:nil
         paletteIndex:0
      durationSeconds:180
           remoteType:remoteType
             remoteID:identifier
        remoteSongID:remoteSongID
            itemCount:0];
}

- (NSDictionary<NSString *, NSString *> *)queryForURL:(NSURL *)URL {
    NSURLComponents *components =
        [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];
    NSMutableDictionary<NSString *, NSString *> *query = [NSMutableDictionary dictionary];
    for (NSURLQueryItem *item in components.queryItems) {
        query[item.name] = item.value;
    }
    return query;
}

- (void)test_songLink_prefersRemoteSongIDAndUsesSongPath {
    SpotifyTrack *track =
        [self trackWithRemoteType:SpotifyTrackRemoteTypeSong
                       identifier:111
                      remoteSongID:222];

    NSURL *URL = [SpotifyTrackShareLinkService shareURLForTrack:track];
    NSURLComponents *components =
        [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];

    XCTAssertEqualObjects(components.host, @"music.163.com");
    XCTAssertEqualObjects(components.path, @"/song");
    XCTAssertEqualObjects([self queryForURL:URL][@"id"], @"222");
}

- (void)test_playlistLink_usesPlaylistPathAndIdentifier {
    SpotifyTrack *track =
        [self trackWithRemoteType:SpotifyTrackRemoteTypePlaylist
                       identifier:333
                      remoteSongID:0];

    NSURL *URL = [SpotifyTrackShareLinkService shareURLForTrack:track];
    NSURLComponents *components =
        [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];

    XCTAssertEqualObjects(components.path, @"/playlist");
    XCTAssertEqualObjects([self queryForURL:URL][@"id"], @"333");
}

- (void)test_podcastEpisodeLink_usesDJPath {
    SpotifyTrack *track =
        [self trackWithRemoteType:SpotifyTrackRemoteTypePodcastEpisode
                       identifier:444
                      remoteSongID:555];

    NSURL *URL = [SpotifyTrackShareLinkService shareURLForTrack:track];
    NSURLComponents *components =
        [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];

    XCTAssertEqualObjects(components.path, @"/dj");
    XCTAssertEqualObjects([self queryForURL:URL][@"id"], @"444");
}

- (void)test_localTrack_withoutArtwork_cannotShare {
    SpotifyTrack *track =
        [[SpotifyTrack alloc] initWithTitle:@"本地"
                                    artist:@"测试"
                              artworkTitle:@"本地"
                              paletteIndex:0
                           durationSeconds:180];

    XCTAssertNil([SpotifyTrackShareLinkService shareURLForTrack:track]);
    XCTAssertFalse([SpotifyTrackShareLinkService canShareTrack:track]);
}

- (void)test_localTrack_withArtwork_canShareWithoutLink {
    SpotifyTrack *track =
        [[SpotifyTrack alloc]
            initWithTitle:@"有封面"
                   artist:@"测试"
             artworkTitle:@"封面"
        artworkURLString:@"https://example.com/cover.jpg"
             paletteIndex:0
          durationSeconds:180
               remoteType:SpotifyTrackRemoteTypeNone
                 remoteID:0
            remoteSongID:0
                itemCount:0];

    XCTAssertNil([SpotifyTrackShareLinkService shareURLForTrack:track]);
    XCTAssertTrue([SpotifyTrackShareLinkService canShareTrack:track]);
}

@end
