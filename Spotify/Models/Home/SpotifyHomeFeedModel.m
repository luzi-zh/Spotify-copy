//
//  SpotifyHomeFeedModel.m
//  Spotify
//

#import "SpotifyHomeFeedModel.h"
#import "SpotifyDemoData.h"
#import "SpotifyUserPlaylistStore.h"

@implementation SpotifyHomeFeedModel

- (instancetype)init {
    return [self initWithPlaylists:@[]
                          newSongs:@[]
                      podcastShows:@[]
                   podcastEpisodes:@[]];
}

- (instancetype)initWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                         newSongs:(NSArray<SpotifyTrack *> *)newSongs
                     podcastShows:(NSArray<SpotifyTrack *> *)podcastShows
                  podcastEpisodes:(NSArray<SpotifyTrack *> *)podcastEpisodes {
    self = [super init];
    if (self) {
        BOOL demoEnabled = [SpotifyDemoData isEnabled];

        if (playlists.count > 0) {
            _featuredMix = playlists.firstObject;
            _madeForYouTracks = playlists.count > 1
                ? [playlists subarrayWithRange:NSMakeRange(1, playlists.count - 1)]
                : @[];
        } else if (demoEnabled) {
            _featuredMix = [SpotifyDemoData featuredMix];
            _madeForYouTracks = [SpotifyDemoData madeForYouTracks];
        } else {
            _featuredMix = nil;
            _madeForYouTracks = @[];
        }

        if (podcastShows.count > 0) {
            _featuredPodcast = podcastShows.firstObject;
            _podcastShows = podcastShows.count > 1
                ? [podcastShows subarrayWithRange:NSMakeRange(1, podcastShows.count - 1)]
                : @[];
        } else if (demoEnabled) {
            _featuredPodcast = [SpotifyDemoData featuredPodcast];
            _podcastShows = [SpotifyDemoData podcastShows];
        } else {
            _featuredPodcast = nil;
            _podcastShows = @[];
        }

        if (newSongs.count > 0) {
            _featuredNewRelease = newSongs.firstObject;
            _freshReleaseTracks = newSongs.count > 1
                ? [newSongs subarrayWithRange:NSMakeRange(1, newSongs.count - 1)]
                : @[];
        } else if (demoEnabled) {
            _featuredNewRelease = [SpotifyDemoData featuredNewRelease];
            _freshReleaseTracks = [SpotifyDemoData newReleaseTracks];
        } else {
            _featuredNewRelease = nil;
            _freshReleaseTracks = @[];
        }

        if (podcastEpisodes.count > 0) {
            _podcastEpisodes = [podcastEpisodes copy];
        } else if (demoEnabled) {
            _podcastEpisodes = [SpotifyDemoData podcastEpisodes];
        } else {
            _podcastEpisodes = @[];
        }

        _shortcutTracks = [[self class] userShortcutTracksWithUserPlaylists:
            [SpotifyUserPlaylistStore sharedStore].playlists];
        _sceneCategories = demoEnabled
            ? [SpotifyDemoData sceneCategories]
            : [self realSceneCategories];
        _recentTracks = @[];
    }
    return self;
}

+ (NSArray<SpotifyTrack *> *)userShortcutTracksWithUserPlaylists:(NSArray<SpotifyTrack *> *)userPlaylists {
    SpotifyTrack *likedMusic = [[SpotifyTrack alloc]
        initWithTitle:@"喜欢的音乐"
               artist:@"你收藏的歌曲"
         artworkTitle:@"喜欢"
    artworkURLString:nil
         paletteIndex:5
      durationSeconds:0
           remoteType:SpotifyTrackRemoteTypeNone
             remoteID:0
        remoteSongID:0
            itemCount:0
      localIdentifier:SpotifyLocalCollectionIDLikedMusic
              albumID:0
           albumTitle:nil
                 demo:NO];
    SpotifyTrack *recentPlays = [[SpotifyTrack alloc]
        initWithTitle:@"最近播放"
               artist:@"你的收听记录"
         artworkTitle:@"最近"
    artworkURLString:nil
         paletteIndex:8
      durationSeconds:0
           remoteType:SpotifyTrackRemoteTypeNone
             remoteID:0
        remoteSongID:0
            itemCount:0
      localIdentifier:SpotifyLocalCollectionIDRecentPlays
              albumID:0
           albumTitle:nil
                 demo:NO];

    NSMutableArray<SpotifyTrack *> *shortcuts =
        [NSMutableArray arrayWithObjects:likedMusic, recentPlays, nil];
    for (SpotifyTrack *playlist in userPlaylists) {
        if (shortcuts.count >= 6) {
            break;
        }
        [shortcuts addObject:playlist];
    }
    return [shortcuts copy];
}

- (NSArray<SpotifyHomeCategory *> *)realSceneCategories {
    return @[
        [[SpotifyHomeCategory alloc] initWithTitle:@"通勤路上"
                                          subtitle:@"给早晚高峰加点节奏"
                                        symbolName:@"car.fill"
                                     searchKeyword:@"流行"
                                      paletteIndex:0
                                        collection:nil],
        [[SpotifyHomeCategory alloc] initWithTitle:@"专注工作"
                                          subtitle:@"低干扰的流动背景音"
                                        symbolName:@"circle.dashed"
                                     searchKeyword:@"轻音乐"
                                      paletteIndex:2
                                        collection:nil],
        [[SpotifyHomeCategory alloc] initWithTitle:@"夜晚放松"
                                          subtitle:@"城市霓虹与柔和低音"
                                        symbolName:@"moon.stars.fill"
                                     searchKeyword:@"夜晚"
                                      paletteIndex:5
                                        collection:nil],
        [[SpotifyHomeCategory alloc] initWithTitle:@"运动能量"
                                          subtitle:@"把心率交给节拍"
                                        symbolName:@"bolt.fill"
                                     searchKeyword:@"运动"
                                      paletteIndex:3
                                        collection:nil],
        [[SpotifyHomeCategory alloc] initWithTitle:@"周末派对"
                                          subtitle:@"热门旋律一次听够"
                                        symbolName:@"music.note.list"
                                     searchKeyword:@"电子"
                                      paletteIndex:1
                                        collection:nil],
        [[SpotifyHomeCategory alloc] initWithTitle:@"睡前片刻"
                                          subtitle:@"渐弱的声音陪你入眠"
                                        symbolName:@"bed.double.fill"
                                     searchKeyword:@"助眠"
                                      paletteIndex:9
                                        collection:nil]
    ];
}

@end
