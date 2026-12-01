//
//  SpotifyAccountLibraryView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAccountLibraryMode) {
    SpotifyAccountLibraryModePlaylists = 0,
    SpotifyAccountLibraryModeFollowing = 1
};

@interface SpotifyAccountLibraryView : UIView

@property (nonatomic, assign, readonly) SpotifyAccountLibraryMode mode;
@property (nonatomic, copy, nullable) void (^backBlock)(void);
@property (nonatomic, copy, nullable) void (^createPlaylistBlock)(void);
@property (nonatomic, copy, nullable) void (^emptyActionBlock)(void);
@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(
    SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^followingToggledBlock)(
    SpotifyTrack *artist);

- (instancetype)initWithMode:(SpotifyAccountLibraryMode)mode;
- (void)configureWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                       artists:(NSArray<SpotifyTrack *> *)artists
               followedArtists:(NSArray<SpotifyTrack *> *)followedArtists;
- (void)configureWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                       artists:(NSArray<SpotifyTrack *> *)artists
               followedArtists:(NSArray<SpotifyTrack *> *)followedArtists
                       isGuest:(BOOL)isGuest
                  errorMessage:(nullable NSString *)errorMessage;

@end

NS_ASSUME_NONNULL_END
