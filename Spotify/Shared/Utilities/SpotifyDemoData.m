//
//  SpotifyDemoData.m
//  Spotify
//

#import "SpotifyDemoData.h"

#if DEBUG
static NSNumber *SpotifyDemoDataOverride = nil;
#endif

@implementation SpotifyDemoData

+ (BOOL)isEnabled {
#if DEBUG
    if (SpotifyDemoDataOverride != nil) {
        return SpotifyDemoDataOverride.boolValue;
    }
    NSString *value = [NSProcessInfo processInfo].environment[@"SPOTIFY_DEMO_DATA"];
    return [value isEqualToString:@"1"] || [value.lowercaseString isEqualToString:@"true"];
#else
    return NO;
#endif
}

#if DEBUG
+ (void)setDebugEnabledOverride:(nullable NSNumber *)enabled {
    SpotifyDemoDataOverride = enabled;
}
#endif

+ (SpotifyTrack *)demoTrackWithID:(NSString *)identifier
                            title:(NSString *)title
                           artist:(NSString *)artist
                     artworkTitle:(NSString *)artworkTitle
                     paletteIndex:(NSInteger)paletteIndex
                  durationSeconds:(NSInteger)durationSeconds {
    return [[SpotifyTrack alloc] initWithTitle:title
                                        artist:artist
                                  artworkTitle:artworkTitle
                             artworkURLString:nil
                                  paletteIndex:paletteIndex
                               durationSeconds:durationSeconds
                                    remoteType:SpotifyTrackRemoteTypeNone
                                      remoteID:0
                                 remoteSongID:0
                                     itemCount:0
                               localIdentifier:identifier
                                       albumID:0
                                    albumTitle:nil
                                          demo:YES];
}

+ (SpotifyTrack *)initialTrack {
    return [self demoTrackWithID:@"demo.track.night_drive"
                           title:@"夜间驰骋"
                          artist:@"诺瓦·莱恩"
                    artworkTitle:@"夜间驰骋"
                    paletteIndex:5
                 durationSeconds:226];
}

+ (SpotifyTrack *)featuredMix {
    return [self demoTrackWithID:@"demo.playlist.night_radio"
                           title:@"夜行电台"
                          artist:@"合成器 · 独立流行 · 低照度"
                    artworkTitle:@"夜行"
                    paletteIndex:5
                 durationSeconds:226];
}

+ (SpotifyTrack *)featuredPodcast {
    return [self demoTrackWithID:@"demo.podcast.creative_hour"
                           title:@"创意一小时"
                          artist:@"下班后的灵感补给"
                    artworkTitle:@"创意"
                    paletteIndex:8
                 durationSeconds:2664];
}

+ (SpotifyTrack *)featuredNewRelease {
    return [self demoTrackWithID:@"demo.playlist.new_radar"
                           title:@"新歌雷达"
                          artist:@"本周值得循环的新作"
                    artworkTitle:@"新歌"
                    paletteIndex:4
                 durationSeconds:206];
}

+ (NSArray<SpotifyTrack *> *)madeForYouTracks {
    return @[
        [self demoTrackWithID:@"demo.playlist.neon_horizon"
                        title:@"霓虹地平线"
                       artist:@"合成器浪潮精选"
                 artworkTitle:@"霓虹"
                 paletteIndex:6
              durationSeconds:222],
        [self demoTrackWithID:@"demo.playlist.soft_focus"
                        title:@"柔和焦点"
                       artist:@"安静时光独立音乐"
                 artworkTitle:@"柔和"
                 paletteIndex:2
              durationSeconds:196],
        [self demoTrackWithID:@"demo.playlist.golden_hour"
                        title:@"金色时刻"
                       artist:@"温暖原声精选"
                 artworkTitle:@"金色"
                 paletteIndex:0
              durationSeconds:214],
        [self demoTrackWithID:@"demo.playlist.after_dark"
                        title:@"夜幕之后"
                       artist:@"深夜电子音乐"
                 artworkTitle:@"夜幕"
                 paletteIndex:1
              durationSeconds:238]
    ];
}

+ (NSArray<SpotifyTrack *> *)podcastShows {
    return @[
        [self demoTrackWithID:@"demo.podcast.design_details"
                        title:@"设计细节"
                       artist:@"从日常物件聊设计"
                 artworkTitle:@"设计"
                 paletteIndex:2
              durationSeconds:2341],
        [self demoTrackWithID:@"demo.podcast.after_work"
                        title:@"下班以后"
                       artist:@"成年人的松弛感指南"
                 artworkTitle:@"下班"
                 paletteIndex:0
              durationSeconds:2860],
        [self demoTrackWithID:@"demo.podcast.field_notes"
                        title:@"田野笔记"
                       artist:@"声音里的自然与远方"
                 artworkTitle:@"田野"
                 paletteIndex:7
              durationSeconds:2210]
    ];
}

+ (NSArray<SpotifyTrack *> *)podcastEpisodes {
    return @[
        [self demoTrackWithID:@"demo.episode.attention"
                        title:@"如何保护你的注意力"
                       artist:@"创意一小时 · EP. 128"
                 artworkTitle:@"注意力"
                 paletteIndex:8
              durationSeconds:2480],
        [self demoTrackWithID:@"demo.episode.chair"
                        title:@"一把椅子的十年"
                       artist:@"设计细节 · 第 42 期"
                 artworkTitle:@"椅子"
                 paletteIndex:2
              durationSeconds:2125],
        [self demoTrackWithID:@"demo.episode.slow"
                        title:@"允许自己慢一点"
                       artist:@"下班以后 · Vol. 76"
                 artworkTitle:@"慢一点"
                 paletteIndex:0
              durationSeconds:2670]
    ];
}

+ (NSArray<SpotifyTrack *> *)newReleaseTracks {
    return @[
        [self demoTrackWithID:@"demo.song.glass_tide"
                        title:@"玻璃潮汐"
                       artist:@"洛拉·雷恩"
                 artworkTitle:@"玻璃潮"
                 paletteIndex:2
              durationSeconds:192],
        [self demoTrackWithID:@"demo.song.channel_two"
                        title:@"第二频道"
                       artist:@"岚光"
                 artworkTitle:@"频道 02"
                 paletteIndex:5
              durationSeconds:218],
        [self demoTrackWithID:@"demo.song.last_page"
                        title:@"夏天的最后一页"
                       artist:@"六月星辰乐队"
                 artworkTitle:@"夏末"
                 paletteIndex:0
              durationSeconds:205],
        [self demoTrackWithID:@"demo.song.toward_light"
                        title:@"向光生长"
                       artist:@"白昼电台"
                 artworkTitle:@"向光"
                 paletteIndex:7
              durationSeconds:214]
    ];
}

+ (NSArray<SpotifyHomeCategory *> *)sceneCategories {
    return @[
        [[SpotifyHomeCategory alloc]
            initWithTitle:@"通勤路上"
                 subtitle:@"给早晚高峰加点节奏"
               symbolName:@"car.fill"
            searchKeyword:@"流行"
             paletteIndex:0
               collection:[self demoTrackWithID:@"demo.scene.commute"
                                          title:@"通勤路上"
                                         artist:@"轻快流行 · 城市节拍"
                                   artworkTitle:@"通勤"
                                   paletteIndex:0
                                durationSeconds:200]],
        [[SpotifyHomeCategory alloc]
            initWithTitle:@"专注工作"
                 subtitle:@"低干扰的流动背景音"
               symbolName:@"circle.dashed"
            searchKeyword:@"轻音乐"
             paletteIndex:2
               collection:[self demoTrackWithID:@"demo.scene.focus"
                                          title:@"专注工作"
                                         artist:@"氛围电子 · 器乐精选"
                                   artworkTitle:@"专注"
                                   paletteIndex:2
                                durationSeconds:200]],
        [[SpotifyHomeCategory alloc]
            initWithTitle:@"夜晚放松"
                 subtitle:@"城市霓虹与柔和低音"
               symbolName:@"moon.stars.fill"
            searchKeyword:@"夜晚"
             paletteIndex:5
               collection:[self demoTrackWithID:@"demo.scene.night"
                                          title:@"夜晚放松"
                                         artist:@"独立流行 · 慢速电子"
                                   artworkTitle:@"夜晚"
                                   paletteIndex:5
                                durationSeconds:200]],
        [[SpotifyHomeCategory alloc]
            initWithTitle:@"运动能量"
                 subtitle:@"把心率交给节拍"
               symbolName:@"bolt.fill"
            searchKeyword:@"运动"
             paletteIndex:3
               collection:[self demoTrackWithID:@"demo.scene.workout"
                                          title:@"运动能量"
                                         artist:@"高能节拍 · 流行热单"
                                   artworkTitle:@"能量"
                                   paletteIndex:3
                                durationSeconds:200]]
    ];
}

+ (NSArray<SpotifyTrack *> *)libraryPlaylists {
    return [self madeForYouTracks];
}

+ (NSArray<SpotifyTrack *> *)libraryArtists {
    return @[
        [self demoTrackWithID:@"demo.artist.luna_park"
                        title:@"月神公园"
                       artist:@"独立流行"
                 artworkTitle:@"月神"
                 paletteIndex:7
              durationSeconds:1],
        [self demoTrackWithID:@"demo.artist.paper_sun"
                        title:@"纸太阳乐队"
                       artist:@"另类摇滚"
                 artworkTitle:@"太阳"
                 paletteIndex:3
              durationSeconds:1],
        [self demoTrackWithID:@"demo.artist.june_stars"
                        title:@"六月星辰乐队"
                       artist:@"独立摇滚"
                 artworkTitle:@"六月"
                 paletteIndex:5
              durationSeconds:1],
        [self demoTrackWithID:@"demo.artist.milo_grey"
                        title:@"米洛·格雷"
                       artist:@"实验电子"
                 artworkTitle:@"米洛"
                 paletteIndex:9
              durationSeconds:1]
    ];
}

+ (NSArray<SpotifyTrack *> *)libraryAlbums {
    return @[
        [self demoTrackWithID:@"demo.album.neon"
                        title:@"霓虹地平线"
                       artist:@"岚光"
                 artworkTitle:@"霓虹"
                 paletteIndex:6
              durationSeconds:1],
        [self demoTrackWithID:@"demo.album.soft_focus"
                        title:@"柔和焦点"
                       artist:@"白昼电台"
                 artworkTitle:@"柔和"
                 paletteIndex:2
              durationSeconds:1],
        [self demoTrackWithID:@"demo.album.golden_hour"
                        title:@"金色时刻"
                       artist:@"洛拉·雷恩"
                 artworkTitle:@"金色"
                 paletteIndex:0
              durationSeconds:1]
    ];
}

+ (NSArray<SpotifyTrack *> *)libraryPodcasts {
    return [self podcastShows];
}

+ (NSArray<SpotifyTrack *> *)followingArtists {
    return [self libraryArtists];
}

+ (NSArray<SpotifyTrack *> *)tracksForCollection:(SpotifyTrack *)collection {
    if (![self isEnabled] || !collection.isDemo) {
        return @[];
    }
    NSString *prefix = collection.localIdentifier ?: @"demo.collection";
    NSArray<NSArray<id> *> *rows = @[
        @[@"午夜脉冲", @"岚光", @218],
        @[@"蓝色路灯", @"诺瓦·莱恩", @205],
        @[@"纸上月光", @"白昼电台", @216],
        @[@"夏日留声", @"洛拉·雷恩", @212],
        @[@"极光", @"月神公园", @201]
    ];
    NSMutableArray<SpotifyTrack *> *tracks = [NSMutableArray arrayWithCapacity:rows.count];
    for (NSUInteger index = 0; index < rows.count; index++) {
        NSArray<id> *row = rows[index];
        NSString *trackID = [NSString stringWithFormat:@"%@.track.%lu",
                             prefix, (unsigned long)index];
        [tracks addObject:[self demoTrackWithID:trackID
                                          title:row[0]
                                         artist:row[1]
                                   artworkTitle:row[0]
                                   paletteIndex:(collection.paletteIndex + (NSInteger)index) % 10
                                durationSeconds:[row[2] integerValue]]];
    }
    return [tracks copy];
}

+ (NSArray<SpotifySearchResult *> *)searchResultsMatchingQuery:(NSString *)query {
    if (![self isEnabled]) {
        return @[];
    }
    NSString *trimmed = [query stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSMutableArray<SpotifySearchResult *> *results = [NSMutableArray array];
    NSArray<SpotifyTrack *> *songs = [self newReleaseTracks];
    for (SpotifyTrack *track in songs) {
        if (trimmed.length == 0 ||
            [track.title rangeOfString:trimmed options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [track.artist rangeOfString:trimmed options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [results addObject:[[SpotifySearchResult alloc] initWithTrack:track
                                                                     kind:SpotifySearchResultKindTrack
                                                                typeTitle:@"歌曲"]];
        }
    }
    for (SpotifyTrack *playlist in [self madeForYouTracks]) {
        if (trimmed.length == 0 ||
            [playlist.title rangeOfString:trimmed options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [results addObject:[[SpotifySearchResult alloc] initWithTrack:playlist
                                                                     kind:SpotifySearchResultKindCollection
                                                                typeTitle:@"歌单"]];
        }
    }
    return [results copy];
}

@end
