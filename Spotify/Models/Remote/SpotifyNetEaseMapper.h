//
//  SpotifyNetEaseMapper.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyNetEaseMapper : NSObject

+ (nullable SpotifyTrack *)songFromDictionary:(NSDictionary<NSString *, id> *)dictionary;
+ (nullable SpotifyTrack *)playlistFromDictionary:(NSDictionary<NSString *, id> *)dictionary;
+ (nullable SpotifyTrack *)albumFromDictionary:(NSDictionary<NSString *, id> *)dictionary;
+ (nullable SpotifyTrack *)artistFromDictionary:(NSDictionary<NSString *, id> *)dictionary;
+ (nullable SpotifyTrack *)radioFromDictionary:(NSDictionary<NSString *, id> *)dictionary;
+ (nullable SpotifyTrack *)podcastEpisodeFromDictionary:(NSDictionary<NSString *, id> *)dictionary
                                          fallbackRadio:(nullable SpotifyTrack *)fallbackRadio;

+ (NSString *)artistNamesFromSongDictionary:(NSDictionary<NSString *, id> *)dictionary;

@end

NS_ASSUME_NONNULL_END
