//
//  SpotifyLibraryModel.m
//  Spotify
//

#import "SpotifyLibraryModel.h"
#import "SpotifyDemoData.h"

@implementation SpotifyLibraryModel

- (instancetype)init {
    return [self initWithPlaylists:@[]
                           artists:@[]
                            albums:@[]
                          podcasts:@[]];
}

- (instancetype)initWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                          artists:(NSArray<SpotifyTrack *> *)artists
                           albums:(NSArray<SpotifyTrack *> *)albums
                         podcasts:(NSArray<SpotifyTrack *> *)podcasts {
    self = [super init];
    if (self) {
        _filterTitles = @[@"歌单", @"艺人", @"专辑", @"播客"];
        BOOL demoEnabled = [SpotifyDemoData isEnabled];
        NSArray<SpotifyTrack *> *playlistGroup =
            playlists.count > 0 ? [playlists copy] : (demoEnabled ? [SpotifyDemoData libraryPlaylists] : @[]);
        NSArray<SpotifyTrack *> *artistGroup =
            artists.count > 0 ? [artists copy] : (demoEnabled ? [SpotifyDemoData libraryArtists] : @[]);
        NSArray<SpotifyTrack *> *albumGroup =
            albums.count > 0 ? [albums copy] : (demoEnabled ? [SpotifyDemoData libraryAlbums] : @[]);
        NSArray<SpotifyTrack *> *podcastGroup =
            podcasts.count > 0 ? [podcasts copy] : (demoEnabled ? [SpotifyDemoData libraryPodcasts] : @[]);

        _libraryGroups = @[
            playlistGroup,
            artistGroup,
            albumGroup,
            podcastGroup
        ];
        _subtitleGroups = @[
            [self subtitlesForPlaylists:playlistGroup],
            [self subtitlesForArtists:artistGroup],
            [self subtitlesForAlbums:albumGroup],
            [self subtitlesForPodcasts:podcastGroup]
        ];
    }
    return self;
}

- (NSArray<NSString *> *)subtitlesForPlaylists:(NSArray<SpotifyTrack *> *)tracks {
    NSMutableArray<NSString *> *subtitles = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SpotifyTrack *track in tracks) {
        if (track.remoteType == SpotifyTrackRemoteTypePlaylist) {
            [subtitles addObject:
                [NSString stringWithFormat:@"网易云歌单 · %ld 首歌曲",
                 (long)track.itemCount]];
        } else if (track.isDemo) {
            [subtitles addObject:@"演示歌单"];
        } else {
            [subtitles addObject:
                [NSString stringWithFormat:@"自建歌单 · %ld 首歌曲",
                 (long)track.itemCount]];
        }
    }
    return subtitles;
}

- (NSArray<NSString *> *)subtitlesForArtists:(NSArray<SpotifyTrack *> *)tracks {
    NSMutableArray<NSString *> *subtitles = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SpotifyTrack *track in tracks) {
        if (track.remoteType == SpotifyTrackRemoteTypeArtist) {
            [subtitles addObject:[NSString stringWithFormat:@"热门艺人 · %@", track.artist]];
        } else if (track.isDemo) {
            [subtitles addObject:@"演示艺人"];
        } else {
            [subtitles addObject:@"艺人"];
        }
    }
    return subtitles;
}

- (NSArray<NSString *> *)subtitlesForAlbums:(NSArray<SpotifyTrack *> *)tracks {
    NSMutableArray<NSString *> *subtitles = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SpotifyTrack *track in tracks) {
        if (track.remoteType == SpotifyTrackRemoteTypeAlbum) {
            [subtitles addObject:[NSString stringWithFormat:@"网易云新专辑 · %@", track.artist]];
        } else if (track.isDemo) {
            [subtitles addObject:@"演示专辑"];
        } else {
            [subtitles addObject:@"专辑"];
        }
    }
    return subtitles;
}

- (NSArray<NSString *> *)subtitlesForPodcasts:(NSArray<SpotifyTrack *> *)tracks {
    NSMutableArray<NSString *> *subtitles = [NSMutableArray arrayWithCapacity:tracks.count];
    for (SpotifyTrack *track in tracks) {
        if (track.remoteType == SpotifyTrackRemoteTypeRadio) {
            [subtitles addObject:
                [NSString stringWithFormat:@"热门播客 · %ld 期节目",
                 (long)track.itemCount]];
        } else if (track.isDemo) {
            [subtitles addObject:@"演示播客"];
        } else {
            [subtitles addObject:@"播客"];
        }
    }
    return subtitles;
}

@end
