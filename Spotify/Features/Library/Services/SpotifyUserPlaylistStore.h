//
//  SpotifyUserPlaylistStore.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifyUserPlaylistsDidChangeNotification;

@interface SpotifyUserPlaylistStore : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *playlists;
@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *remotePlaylists;
@property (nonatomic, assign, readonly) NSInteger totalUserPlaylistCount;

+ (instancetype)sharedStore;

- (instancetype)initWithUserDefaults:(NSUserDefaults *)userDefaults;
- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults NS_DESIGNATED_INITIALIZER;

- (nullable SpotifyTrack *)addPlaylistNamed:(NSString *)name;
- (nullable SpotifyTrack *)playlistWithIdentifier:(NSString *)identifier;
- (NSArray<SpotifyTrack *> *)tracksForPlaylistWithIdentifier:(NSString *)identifier;
- (BOOL)addTrack:(SpotifyTrack *)track toPlaylistWithIdentifier:(NSString *)identifier;
- (BOOL)removeTrack:(SpotifyTrack *)track fromPlaylistWithIdentifier:(NSString *)identifier;
- (void)updateRemotePlaylists:(NSArray<SpotifyTrack *> *)remotePlaylists;

@end

NS_ASSUME_NONNULL_END
