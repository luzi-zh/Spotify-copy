//
//  SpotifyTrackShareLinkService.m
//  Spotify
//

#import "SpotifyTrackShareLinkService.h"

@implementation SpotifyTrackShareLinkService

+ (nullable NSURL *)shareURLForTrack:(SpotifyTrack *)track {
    long long identifier = track.remoteID;
    NSString *path = nil;
    switch (track.remoteType) {
        case SpotifyTrackRemoteTypeSong:
            identifier = track.remoteSongID > 0 ? track.remoteSongID : track.remoteID;
            path = @"song";
            break;
        case SpotifyTrackRemoteTypePlaylist:
            path = @"playlist";
            break;
        case SpotifyTrackRemoteTypeAlbum:
            path = @"album";
            break;
        case SpotifyTrackRemoteTypeArtist:
            path = @"artist";
            break;
        case SpotifyTrackRemoteTypeRadio:
            path = @"djradio";
            break;
        case SpotifyTrackRemoteTypePodcastEpisode:
            path = @"dj";
            break;
        case SpotifyTrackRemoteTypeNone:
            break;
    }
    if (path == nil || identifier <= 0) {
        return nil;
    }

    NSURLComponents *components = [NSURLComponents componentsWithString:@"https://music.163.com"];
    components.path = [@"/" stringByAppendingString:path];
    components.queryItems = @[[NSURLQueryItem queryItemWithName:@"id"
                                                          value:@(identifier).stringValue]];
    return components.URL;
}

+ (BOOL)canShareTrack:(SpotifyTrack *)track {
    return [self shareURLForTrack:track] != nil || track.artworkURLString.length > 0;
}

@end
