//
//  SpotifyNetEaseMapper.m
//  Spotify
//

#import "SpotifyNetEaseMapper.h"
#import <YYModel/YYModel.h>

static NSString *SpotifyTrimmedString(NSString *value, NSUInteger maximumLength) {
    if (![value isKindOfClass:[NSString class]]) {
        return @"";
    }
    NSString *text = [value stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (maximumLength > 0 && text.length > maximumLength) {
        text = [[text substringToIndex:maximumLength] stringByAppendingString:@"…"];
    }
    return text;
}

static NSString *SpotifyHTTPSURLString(NSString *URLString) {
    if (![URLString isKindOfClass:[NSString class]]) {
        return @"";
    }
    if ([URLString.lowercaseString hasPrefix:@"http://"]) {
        return [[@"https://" stringByAppendingString:[URLString substringFromIndex:7]]
            copy];
    }
    return URLString;
}

static NSInteger SpotifyPaletteIndexForIdentifier(long long identifier) {
    NSString *identifierString = [NSString stringWithFormat:@"%lld", identifier];
    if (identifierString.length == 0) {
        return 0;
    }
    NSUInteger hash = 0;
    for (NSUInteger index = 0; index < identifierString.length; index++) {
        hash = (hash * 31u) + [identifierString characterAtIndex:index];
    }
    return (NSInteger)(hash % 10u);
}

#pragma mark - NetEase YYModel DTOs

@interface SpotifyNetEaseArtistDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, assign) NSInteger musicSize;
@property (nonatomic, assign) NSInteger albumSize;
@property (nonatomic, copy, nullable) NSString *briefDesc;
@property (nonatomic, copy, nullable) NSString *picUrl;
@end

@implementation SpotifyNetEaseArtistDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
@end

@interface SpotifyNetEaseAlbumDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, copy, nullable) NSString *picUrl;
@property (nonatomic, assign) NSInteger size;
@property (nonatomic, strong, nullable) SpotifyNetEaseArtistDTO *artist;
@property (nonatomic, copy, nullable) NSArray<SpotifyNetEaseArtistDTO *> *artists;
@end

@implementation SpotifyNetEaseAlbumDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
+ (NSDictionary<NSString *, id> *)modelContainerPropertyGenericClass {
    return @{@"artists" : [SpotifyNetEaseArtistDTO class]};
}
@end

@interface SpotifyNetEaseSongDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, assign) NSInteger durationMs;
@property (nonatomic, copy, nullable) NSArray<SpotifyNetEaseArtistDTO *> *artists;
@property (nonatomic, strong, nullable) SpotifyNetEaseAlbumDTO *album;
@property (nonatomic, copy, nullable) NSString *picUrl;
@end

@implementation SpotifyNetEaseSongDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{
        @"identifier" : @"id",
        @"durationMs" : @[@"dt", @"duration"],
        @"artists" : @[@"ar", @"artists"],
        @"album" : @[@"al", @"album"]
    };
}
+ (NSDictionary<NSString *, id> *)modelContainerPropertyGenericClass {
    return @{@"artists" : [SpotifyNetEaseArtistDTO class]};
}
@end

@interface SpotifyNetEaseCreatorDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *nickname;
@end

@implementation SpotifyNetEaseCreatorDTO
@end

@interface SpotifyNetEasePlaylistDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, strong, nullable) SpotifyNetEaseCreatorDTO *creator;
@property (nonatomic, copy, nullable) NSArray<NSString *> *tags;
@property (nonatomic, copy, nullable) NSString *playlistDescription;
@property (nonatomic, copy, nullable) NSString *coverImgUrl;
@property (nonatomic, copy, nullable) NSString *picUrl;
@property (nonatomic, assign) NSInteger trackCount;
@end

@implementation SpotifyNetEasePlaylistDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{
        @"identifier" : @"id",
        @"playlistDescription" : @"description"
    };
}
+ (NSDictionary<NSString *, id> *)modelContainerPropertyGenericClass {
    return @{@"tags" : [NSString class]};
}
@end

@interface SpotifyNetEaseRadioDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, assign) NSInteger programCount;
@property (nonatomic, assign) NSInteger subCount;
@property (nonatomic, copy, nullable) NSString *desc;
@property (nonatomic, copy, nullable) NSString *picUrl;
@end

@implementation SpotifyNetEaseRadioDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
@end

@interface SpotifyNetEaseProgramMainSongDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@end

@implementation SpotifyNetEaseProgramMainSongDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
@end

@interface SpotifyNetEaseProgramDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, strong, nullable) SpotifyNetEaseProgramMainSongDTO *mainSong;
@property (nonatomic, strong, nullable) SpotifyNetEaseRadioDTO *radio;
@property (nonatomic, copy, nullable) NSString *coverUrl;
@property (nonatomic, assign) NSInteger duration;
@end

@implementation SpotifyNetEaseProgramDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
@end

#pragma mark - Mapper Implementation

@implementation SpotifyNetEaseMapper

+ (NSString *)artistNamesFromSongDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return @"未知艺人";
    }
    SpotifyNetEaseSongDTO *dto = [SpotifyNetEaseSongDTO yy_modelWithDictionary:dictionary];
    return [self artistNamesFromDTO:dto];
}

+ (NSString *)artistNamesFromDTO:(nullable SpotifyNetEaseSongDTO *)dto {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (SpotifyNetEaseArtistDTO *artist in dto.artists) {
        if (![artist isKindOfClass:[SpotifyNetEaseArtistDTO class]]) {
            continue;
        }
        NSString *name = SpotifyTrimmedString(artist.name, 0);
        if (name.length > 0 && ![names containsObject:name]) {
            [names addObject:name];
        }
        if (names.count == 3) {
            break;
        }
    }
    return names.count > 0 ? [names componentsJoinedByString:@" / "] : @"未知艺人";
}

+ (SpotifyTrack *)songFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEaseSongDTO *dto = [SpotifyNetEaseSongDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *albumTitle = SpotifyTrimmedString(dto.album.name, 0);
    NSString *artworkURLString = SpotifyHTTPSURLString(dto.album.picUrl ?: @"");
    if (artworkURLString.length == 0) {
        artworkURLString = SpotifyHTTPSURLString(dto.picUrl ?: @"");
    }

    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:[self artistNamesFromDTO:dto]
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:MAX(1, dto.durationMs / 1000)
           remoteType:SpotifyTrackRemoteTypeSong
             remoteID:dto.identifier
        remoteSongID:dto.identifier
            itemCount:0
      localIdentifier:nil
              albumID:dto.album.identifier
           albumTitle:albumTitle.length > 0 ? albumTitle : nil
                 demo:NO];
}

+ (SpotifyTrack *)playlistFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEasePlaylistDTO *dto =
        [SpotifyNetEasePlaylistDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *creatorName = SpotifyTrimmedString(dto.creator.nickname, 30);
    NSMutableArray<NSString *> *tags = [NSMutableArray array];
    for (id tag in dto.tags) {
        NSString *tagString = [tag isKindOfClass:[NSString class]] ? tag : [tag description];
        NSString *tagText = SpotifyTrimmedString(tagString, 16);
        if (tagText.length > 0 && ![tagText isEqualToString:@"全部"]) {
            [tags addObject:tagText];
        }
    }
    NSString *tagText = tags.count > 0 ? [tags componentsJoinedByString:@" · "] : @"";
    if (tagText.length == 0) {
        tagText = SpotifyTrimmedString(dto.playlistDescription, 48);
    }
    if (tagText.length == 0) {
        tagText = creatorName.length > 0 ? creatorName : @"网易云音乐歌单";
    }

    NSString *artworkURLString = SpotifyHTTPSURLString(dto.coverImgUrl ?: @"");
    if (artworkURLString.length == 0) {
        artworkURLString = SpotifyHTTPSURLString(dto.picUrl ?: @"");
    }

    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:tagText
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:1
           remoteType:SpotifyTrackRemoteTypePlaylist
             remoteID:dto.identifier
        remoteSongID:0
            itemCount:dto.trackCount];
}

+ (SpotifyTrack *)albumFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEaseAlbumDTO *dto = [SpotifyNetEaseAlbumDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *artistName = SpotifyTrimmedString(dto.artist.name, 40);
    if (artistName.length == 0 && dto.artists.count > 0) {
        artistName = SpotifyTrimmedString(dto.artists.firstObject.name, 40);
    }
    NSString *subtitle = artistName.length > 0
        ? [NSString stringWithFormat:@"%@ · %ld 首", artistName, (long)dto.size]
        : @"网易云音乐专辑";

    NSString *artworkURLString = SpotifyHTTPSURLString(dto.picUrl ?: @"");
    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:subtitle
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:1
           remoteType:SpotifyTrackRemoteTypeAlbum
             remoteID:dto.identifier
        remoteSongID:0
            itemCount:dto.size];
}

+ (SpotifyTrack *)artistFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEaseArtistDTO *dto = [SpotifyNetEaseArtistDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *subtitle;
    if (dto.musicSize > 0) {
        subtitle = [NSString stringWithFormat:@"%ld 首歌曲 · %ld 张专辑",
                    (long)dto.musicSize, (long)dto.albumSize];
    } else {
        NSString *briefDescription = SpotifyTrimmedString(dto.briefDesc, 52);
        subtitle = briefDescription.length > 0 ? briefDescription : @"网易云音乐艺人";
    }

    NSString *artworkURLString = SpotifyHTTPSURLString(dto.picUrl ?: @"");
    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:subtitle
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:1
           remoteType:SpotifyTrackRemoteTypeArtist
             remoteID:dto.identifier
        remoteSongID:0
            itemCount:dto.musicSize];
}

+ (SpotifyTrack *)radioFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEaseRadioDTO *dto = [SpotifyNetEaseRadioDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *subtitle = dto.programCount > 0
        ? [NSString stringWithFormat:@"%ld 期节目 · %ld 人订阅",
           (long)dto.programCount, (long)dto.subCount]
        : SpotifyTrimmedString(dto.desc, 52);
    if (subtitle.length == 0) {
        subtitle = @"网易云音乐播客";
    }

    NSString *artworkURLString = SpotifyHTTPSURLString(dto.picUrl ?: @"");
    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:subtitle
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:1
           remoteType:SpotifyTrackRemoteTypeRadio
             remoteID:dto.identifier
        remoteSongID:0
            itemCount:dto.programCount];
}

+ (SpotifyTrack *)podcastEpisodeFromDictionary:(NSDictionary<NSString *, id> *)dictionary
                                  fallbackRadio:(SpotifyTrack *)fallbackRadio {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return nil;
    }
    SpotifyNetEaseProgramDTO *dto =
        [SpotifyNetEaseProgramDTO yy_modelWithDictionary:dictionary];
    NSString *title = SpotifyTrimmedString(dto.name, 0);
    if (title.length == 0 || dto.identifier == 0) {
        return nil;
    }

    NSString *radioName = SpotifyTrimmedString(dto.radio.name, 40);
    if (radioName.length == 0) {
        radioName = fallbackRadio.title;
    }
    NSString *subtitle = radioName.length > 0 ? radioName : @"网易云音乐播客 · 单集";

    NSString *artworkURLString = SpotifyHTTPSURLString(dto.coverUrl ?: @"");
    if (artworkURLString.length == 0 && fallbackRadio) {
        artworkURLString = fallbackRadio.artworkURLString;
    }
    return [[SpotifyTrack alloc]
        initWithTitle:title
               artist:subtitle
         artworkTitle:title
    artworkURLString:artworkURLString.length > 0 ? artworkURLString : nil
         paletteIndex:SpotifyPaletteIndexForIdentifier(dto.identifier)
      durationSeconds:MAX(1, dto.duration / 1000)
           remoteType:SpotifyTrackRemoteTypePodcastEpisode
             remoteID:dto.identifier
        remoteSongID:dto.mainSong.identifier
            itemCount:0];
}

@end
