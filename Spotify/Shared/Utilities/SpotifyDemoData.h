//
//  SpotifyDemoData.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyHomeCategory.h"
#import "SpotifySearchResult.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyDemoData : NSObject

+ (BOOL)isEnabled;

#if DEBUG
+ (void)setDebugEnabledOverride:(nullable NSNumber *)enabled;
#endif

+ (SpotifyTrack *)initialTrack;
+ (SpotifyTrack *)featuredMix;
+ (SpotifyTrack *)featuredPodcast;
+ (SpotifyTrack *)featuredNewRelease;
+ (NSArray<SpotifyTrack *> *)madeForYouTracks;
+ (NSArray<SpotifyTrack *> *)podcastShows;
+ (NSArray<SpotifyTrack *> *)podcastEpisodes;
+ (NSArray<SpotifyTrack *> *)newReleaseTracks;
+ (NSArray<SpotifyHomeCategory *> *)sceneCategories;

+ (NSArray<SpotifyTrack *> *)libraryPlaylists;
+ (NSArray<SpotifyTrack *> *)libraryArtists;
+ (NSArray<SpotifyTrack *> *)libraryAlbums;
+ (NSArray<SpotifyTrack *> *)libraryPodcasts;
+ (NSArray<SpotifyTrack *> *)followingArtists;

+ (NSArray<SpotifyTrack *> *)tracksForCollection:(SpotifyTrack *)collection;
+ (NSArray<SpotifySearchResult *> *)searchResultsMatchingQuery:(NSString *)query;

@end

NS_ASSUME_NONNULL_END
