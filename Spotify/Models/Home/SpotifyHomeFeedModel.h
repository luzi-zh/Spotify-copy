//
//  SpotifyHomeFeedModel.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyHomeCategory.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeFeedModel : NSObject

@property (nonatomic, strong, readonly, nullable) SpotifyTrack *featuredMix;
@property (nonatomic, strong, readonly, nullable) SpotifyTrack *featuredPodcast;
@property (nonatomic, strong, readonly, nullable) SpotifyTrack *featuredNewRelease;
@property (nonatomic, copy, readonly) NSArray<SpotifyHomeCategory *> *sceneCategories;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *shortcutTracks;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *madeForYouTracks;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *recentTracks;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *podcastShows;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *podcastEpisodes;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *freshReleaseTracks;

- (instancetype)initWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                         newSongs:(NSArray<SpotifyTrack *> *)newSongs
                     podcastShows:(NSArray<SpotifyTrack *> *)podcastShows
                  podcastEpisodes:(NSArray<SpotifyTrack *> *)podcastEpisodes;

+ (NSArray<SpotifyTrack *> *)userShortcutTracksWithUserPlaylists:(NSArray<SpotifyTrack *> *)userPlaylists;

@end

NS_ASSUME_NONNULL_END
