//
//  SpotifyTrack.m
//  Spotify
//

#import "SpotifyTrack.h"

NSString * const SpotifyLocalCollectionIDLikedMusic = @"spotify.local.liked_music";
NSString * const SpotifyLocalCollectionIDRecentPlays = @"spotify.local.recent_plays";

@interface SpotifyTrack ()

@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *artist;
@property (nonatomic, copy, readwrite) NSString *artworkTitle;
@property (nonatomic, copy, readwrite, nullable) NSString *artworkURLString;
@property (nonatomic, assign, readwrite) NSInteger paletteIndex;
@property (nonatomic, assign, readwrite) NSInteger durationSeconds;
@property (nonatomic, assign, readwrite) SpotifyTrackRemoteType remoteType;
@property (nonatomic, assign, readwrite) long long remoteID;
@property (nonatomic, assign, readwrite) long long remoteSongID;
@property (nonatomic, assign, readwrite) NSInteger itemCount;
@property (nonatomic, copy, readwrite, nullable) NSString *localIdentifier;
@property (nonatomic, assign, readwrite) long long albumID;
@property (nonatomic, copy, readwrite, nullable) NSString *albumTitle;
@property (nonatomic, assign, readwrite, getter=isDemo) BOOL demo;

@end

@implementation SpotifyTrack

+ (NSArray<NSString *> *)modelPropertyBlacklist {
    return @[@"playable", @"hasRemoteResource", @"stableIdentifier"];
}

- (BOOL)modelCustomTransformFromDictionary:(NSDictionary *)dic {
    (void)dic;
    if (_title.length == 0 || ![_artist isKindOfClass:[NSString class]]) {
        return NO;
    }
    if (_artworkTitle.length == 0) {
        _artworkTitle = [_title copy];
    }
    if (_artworkURLString.length == 0) {
        _artworkURLString = nil;
    }
    if (_localIdentifier.length == 0) {
        _localIdentifier = nil;
    }
    if (_albumTitle.length == 0) {
        _albumTitle = nil;
    }
    if (_durationSeconds <= 0 &&
        (_remoteType != SpotifyTrackRemoteTypeNone || _localIdentifier.length == 0)) {
        _durationSeconds = 1;
    }
    return YES;
}

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds {
    return [self initWithTitle:title
                        artist:artist
                  artworkTitle:artworkTitle
             artworkURLString:nil
                  paletteIndex:paletteIndex
               durationSeconds:durationSeconds
                    remoteType:SpotifyTrackRemoteTypeNone
                      remoteID:0
                 remoteSongID:0
                     itemCount:0
               localIdentifier:nil
                       albumID:0
                    albumTitle:nil
                          demo:NO];
}

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
            artworkURLString:(NSString *)artworkURLString
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds
                   remoteType:(SpotifyTrackRemoteType)remoteType
                     remoteID:(long long)remoteID
                remoteSongID:(long long)remoteSongID
                    itemCount:(NSInteger)itemCount {
    return [self initWithTitle:title
                        artist:artist
                  artworkTitle:artworkTitle
             artworkURLString:artworkURLString
                  paletteIndex:paletteIndex
               durationSeconds:durationSeconds
                    remoteType:remoteType
                      remoteID:remoteID
                 remoteSongID:remoteSongID
                     itemCount:itemCount
               localIdentifier:nil
                       albumID:0
                    albumTitle:nil
                          demo:NO];
}

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
            artworkURLString:(NSString *)artworkURLString
                 paletteIndex:(NSInteger)paletteIndex
              durationSeconds:(NSInteger)durationSeconds
                   remoteType:(SpotifyTrackRemoteType)remoteType
                     remoteID:(long long)remoteID
                remoteSongID:(long long)remoteSongID
                    itemCount:(NSInteger)itemCount
              localIdentifier:(NSString *)localIdentifier
                      albumID:(long long)albumID
                   albumTitle:(NSString *)albumTitle
                         demo:(BOOL)demo {
    self = [super init];
    if (self) {
        _title = [title copy];
        _artist = [artist copy];
        _artworkTitle = [artworkTitle copy];
        _artworkURLString = artworkURLString.length > 0 ? [artworkURLString copy] : nil;
        _paletteIndex = paletteIndex;
        _durationSeconds = durationSeconds;
        _remoteType = remoteType;
        _remoteID = remoteID;
        _remoteSongID = remoteSongID;
        _itemCount = itemCount;
        _localIdentifier = localIdentifier.length > 0 ? [localIdentifier copy] : nil;
        _albumID = albumID;
        _albumTitle = albumTitle.length > 0 ? [albumTitle copy] : nil;
        _demo = demo;
    }
    return self;
}

- (instancetype)initWithTitle:(NSString *)title
                       artist:(NSString *)artist
                 artworkTitle:(NSString *)artworkTitle
                 paletteIndex:(NSInteger)paletteIndex {
    return [self initWithTitle:title
                        artist:artist
                  artworkTitle:artworkTitle
                  paletteIndex:paletteIndex
               durationSeconds:206];
}

- (instancetype)trackBySettingArtworkURLString:(NSString *)artworkURLString {
    return [[SpotifyTrack alloc] initWithTitle:self.title
                                        artist:self.artist
                                  artworkTitle:self.artworkTitle
                             artworkURLString:artworkURLString
                                  paletteIndex:self.paletteIndex
                               durationSeconds:self.durationSeconds
                                    remoteType:self.remoteType
                                      remoteID:self.remoteID
                                 remoteSongID:self.remoteSongID
                                     itemCount:self.itemCount
                               localIdentifier:self.localIdentifier
                                       albumID:self.albumID
                                    albumTitle:self.albumTitle
                                          demo:self.isDemo];
}

- (instancetype)trackMarkedAsDemo {
    if (self.isDemo) {
        return self;
    }
    return [[SpotifyTrack alloc] initWithTitle:self.title
                                        artist:self.artist
                                  artworkTitle:self.artworkTitle
                             artworkURLString:self.artworkURLString
                                  paletteIndex:self.paletteIndex
                               durationSeconds:self.durationSeconds
                                    remoteType:self.remoteType
                                      remoteID:self.remoteID
                                 remoteSongID:self.remoteSongID
                                     itemCount:self.itemCount
                               localIdentifier:self.localIdentifier
                                       albumID:self.albumID
                                    albumTitle:self.albumTitle
                                          demo:YES];
}

- (NSDictionary<NSString *, id> *)toDictionary {
    id jsonObject = [self yy_modelToJSONObject];
    return [jsonObject isKindOfClass:[NSDictionary class]] ? jsonObject : @{};
}

+ (nullable instancetype)trackFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    return [self yy_modelWithDictionary:dictionary];
}

- (BOOL)hasRemoteResource {
    return self.remoteType != SpotifyTrackRemoteTypeNone && self.remoteID != 0;
}

- (NSString *)stableIdentifier {
    if (self.hasRemoteResource) {
        return [NSString stringWithFormat:@"remote:%ld:%lld",
                (long)self.remoteType, self.remoteID];
    }
    if (self.localIdentifier.length > 0) {
        return [NSString stringWithFormat:@"local:%@", self.localIdentifier];
    }
    return [NSString stringWithFormat:@"fallback:%@|%@|%ld",
            self.title ?: @"",
            self.artist ?: @"",
            (long)self.durationSeconds];
}

- (BOOL)isEqual:(id)object {
    if (self == object) {
        return YES;
    }
    if (![object isKindOfClass:[SpotifyTrack class]]) {
        return NO;
    }
    SpotifyTrack *other = object;
    if (self.hasRemoteResource || other.hasRemoteResource) {
        return self.remoteType == other.remoteType &&
               self.remoteID == other.remoteID;
    }
    if (self.localIdentifier.length > 0 || other.localIdentifier.length > 0) {
        return [self.localIdentifier isEqualToString:other.localIdentifier];
    }
    return [self.title isEqualToString:other.title] &&
           [self.artist isEqualToString:other.artist] &&
           self.durationSeconds == other.durationSeconds;
}

- (NSUInteger)hash {
    if (self.hasRemoteResource) {
        return (NSUInteger)self.remoteType ^ (NSUInteger)self.remoteID;
    }
    if (self.localIdentifier.length > 0) {
        return self.localIdentifier.hash;
    }
    return self.title.hash ^ self.artist.hash ^ (NSUInteger)self.durationSeconds;
}

- (BOOL)isPlayable {
    return self.remoteType == SpotifyTrackRemoteTypeSong ||
           self.remoteType == SpotifyTrackRemoteTypePodcastEpisode;
}

@end
