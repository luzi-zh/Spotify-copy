//
//  SpotifyLibraryModel.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLibraryModel : NSObject

@property (nonatomic, copy, readonly) NSArray<NSString *> *filterTitles;
@property (nonatomic, copy, readonly) NSArray<NSArray<SpotifyTrack *> *> *libraryGroups;
@property (nonatomic, copy, readonly) NSArray<NSArray<NSString *> *> *subtitleGroups;

- (instancetype)initWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                          artists:(NSArray<SpotifyTrack *> *)artists
                           albums:(NSArray<SpotifyTrack *> *)albums
                         podcasts:(NSArray<SpotifyTrack *> *)podcasts;

@end

NS_ASSUME_NONNULL_END
