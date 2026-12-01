//
//  SpotifyTrack.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import <YYModel/YYModel.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const SpotifyLocalCollectionIDLikedMusic;
FOUNDATION_EXPORT NSString * const SpotifyLocalCollectionIDRecentPlays;

typedef NS_ENUM(NSInteger, SpotifyTrackRemoteType) {
    SpotifyTrackRemoteTypeNone = 0,
    SpotifyTrackRemoteTypeSong,
    SpotifyTrackRemoteTypePlaylist,
    SpotifyTrackRemoteTypeAlbum,
    SpotifyTrackRemoteTypeArtist,
    SpotifyTrackRemoteTypeRadio,
    SpotifyTrackRemoteTypePodcastEpisode
};

@interface SpotifyTrack : NSObject <YYModel>

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *artist;
@property (nonatomic, copy, readonly) NSString *artworkTitle;
@property (nonatomic, copy, readonly, nullable) NSString *artworkURLString;
@property (nonatomic, assign, readonly) NSInteger paletteIndex;
@property (nonatomic, assign, readonly) NSInteger durationSeconds;
@property (nonatomic, assign, readonly) SpotifyTrackRemoteType remoteType;
@property (nonatomic, assign, readonly) long long remoteID;
@property (nonatomic, assign, readonly) long long remoteSongID;
@property (nonatomic, assign, readonly) NSInteger itemCount;
@property (nonatomic, copy, readonly, nullable) NSString *localIdentifier;
@property (nonatomic, assign, readonly) long long albumID;
@property (nonatomic, copy, readonly, nullable) NSString *albumTitle;
@property (nonatomic, assign, readonly, getter=isDemo) BOOL demo;
@property (nonatomic, assign, readonly, getter=isPlayable) BOOL playable;
@property (nonatomic, assign, readonly) BOOL hasRemoteResource;
@property (nonatomic, copy, readonly) NSString *stableIdentifier;

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds;

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
            artworkURLString:(nullable NSString *)artworkURLString
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds
                   remoteType:(SpotifyTrackRemoteType)remoteType
                     remoteID:(long long)remoteID
                remoteSongID:(long long)remoteSongID
                    itemCount:(NSInteger)itemCount;

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
            artworkURLString:(nullable NSString *)artworkURLString
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds
                   remoteType:(SpotifyTrackRemoteType)remoteType
                     remoteID:(long long)remoteID
                remoteSongID:(long long)remoteSongID
                    itemCount:(NSInteger)itemCount
              localIdentifier:(nullable NSString *)localIdentifier
                      albumID:(long long)albumID
                   albumTitle:(nullable NSString *)albumTitle
                         demo:(BOOL)demo;

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
                 paletteIndex:(NSInteger)paletteIndex;

- (instancetype)trackBySettingArtworkURLString:(nullable NSString *)artworkURLString;
- (instancetype)trackMarkedAsDemo;

- (NSDictionary<NSString *, id> *)toDictionary;
+ (nullable instancetype)trackFromDictionary:(NSDictionary<NSString *, id> *)dictionary;

@end

NS_ASSUME_NONNULL_END
