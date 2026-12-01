//
//  SpotifyLyricsService.m
//  Spotify
//

#import "SpotifyLyricsService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyLyricLine.h"
#import "SpotifyLyrics.h"
#import <YYModel/YYModel.h>

NSString * const SpotifyLyricsServiceErrorDomain = @"SpotifyLyricsServiceErrorDomain";

@interface SpotifyLyricContentDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *lyric;
@end

@implementation SpotifyLyricContentDTO
@end

@interface SpotifyLyricUserDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *nickname;
@end

@implementation SpotifyLyricUserDTO
@end

@interface SpotifyLyricResponseDTO : NSObject <YYModel>
@property (nonatomic, strong, nullable) SpotifyLyricContentDTO *lrc;
@property (nonatomic, strong, nullable) SpotifyLyricContentDTO *klyric;
@property (nonatomic, strong, nullable) SpotifyLyricContentDTO *tlyric;
@property (nonatomic, strong, nullable) SpotifyLyricUserDTO *lyricUser;
@property (nonatomic, strong, nullable) SpotifyLyricUserDTO *transUser;
@end

@implementation SpotifyLyricResponseDTO
@end

static NSString *SpotifyLyricsTrimmedString(NSString *text) {
    return [text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

@interface SpotifyLyricsService ()

@property (nonatomic, strong, nullable) SpotifyAPITask *activeTask;

- (long long)songIdentifierForTrack:(SpotifyTrack *)track;
- (SpotifyLyrics *)lyricsFromResponse:(NSDictionary<NSString *, id> *)response;
- (NSArray<NSDictionary<NSString *, id> *> *)timedEntriesFromLRC:(NSString *)LRC;
- (BOOL)isCreditEntry:(NSDictionary<NSString *, id> *)entry;
- (NSArray<SpotifyLyricLine *> *)linesFromTimedEntries:
    (NSArray<NSDictionary<NSString *, id> *> *)entries
                                          translationMap:
    (NSDictionary<NSNumber *, NSString *> *)translationMap;
- (NSArray<SpotifyLyricLine *> *)plainLinesFromText:(NSString *)text;
- (NSError *)errorWithCode:(SpotifyLyricsServiceErrorCode)code
                   message:(NSString *)message;

@end

@implementation SpotifyLyricsService

- (void)dealloc {
    [self cancel];
}

- (void)cancel {
    [self.activeTask cancel];
    self.activeTask = nil;
}

- (void)fetchLyricsForTrack:(SpotifyTrack *)track
                 completion:(SpotifyLyricsServiceCompletion)completion {
    if (completion == nil) {
        return;
    }
    [self cancel];
    long long songIdentifier = [self songIdentifierForTrack:track];
    if (songIdentifier <= 0) {
        completion(nil, [self errorWithCode:SpotifyLyricsServiceErrorUnsupportedTrack
                                    message:@"这首歌曲暂时没有可用的在线歌词"]);
        return;
    }

    __weak typeof(self) weakSelf = self;
    self.activeTask = [[SpotifyAPIClient sharedClient]
        GET:@"lyric"
      query:@{@"id" : @(songIdentifier)}
cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
allowingBusinessErrors:YES
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.activeTask = nil;
        if (error) {
            completion(nil, error);
            return;
        }
        completion([self lyricsFromResponse:response], nil);
    }];
}

- (long long)songIdentifierForTrack:(SpotifyTrack *)track {
    if (track.remoteSongID > 0) {
        return track.remoteSongID;
    }
    if (track.remoteType == SpotifyTrackRemoteTypeSong) {
        return track.remoteID;
    }
    return 0;
}

- (SpotifyLyrics *)lyricsFromResponse:(NSDictionary<NSString *, id> *)response {
    SpotifyLyricResponseDTO *dto =
        [SpotifyLyricResponseDTO yy_modelWithDictionary:response];
    NSString *lyricText = dto.lrc.lyric.length > 0
        ? dto.lrc.lyric
        : (dto.klyric.lyric ?: @"");
    NSString *translatedText = dto.tlyric.lyric ?: @"";

    NSArray<NSDictionary<NSString *, id> *> *entries =
        [self timedEntriesFromLRC:lyricText];
    NSMutableArray<NSDictionary<NSString *, id> *> *lyricEntries =
        [NSMutableArray array];
    for (NSDictionary<NSString *, id> *entry in entries) {
        if (![self isCreditEntry:entry]) {
            [lyricEntries addObject:entry];
        }
    }
    BOOL hasTimedLyrics = lyricEntries.count > 0;
    NSArray<SpotifyLyricLine *> *lines = @[];
    if (hasTimedLyrics) {
        NSMutableDictionary<NSNumber *, NSMutableArray<NSString *> *> *translationMap =
            [NSMutableDictionary dictionary];
        for (NSDictionary<NSString *, id> *entry in
             [self timedEntriesFromLRC:translatedText]) {
            NSNumber *key = entry[@"milliseconds"];
            NSString *text = entry[@"text"];
            if (key == nil || text.length == 0) {
                continue;
            }
            NSMutableArray<NSString *> *translations =
                translationMap[key] ?: [NSMutableArray array];
            if (![translations containsObject:text]) {
                [translations addObject:text];
            }
            translationMap[key] = translations;
        }

        NSMutableDictionary<NSNumber *, NSString *> *joinedTranslations =
            [NSMutableDictionary dictionaryWithCapacity:translationMap.count];
        [translationMap enumerateKeysAndObjectsUsingBlock:
            ^(NSNumber *key, NSMutableArray<NSString *> *translations, BOOL *stop) {
            joinedTranslations[key] = [translations componentsJoinedByString:@"\n"];
        }];
        lines = [self linesFromTimedEntries:lyricEntries
                            translationMap:joinedTranslations];
    } else {
        lines = [self plainLinesFromText:lyricText];
    }

    NSMutableArray<NSString *> *credits = [NSMutableArray array];
    NSString *lyricUserName = dto.lyricUser.nickname;
    if ([lyricUserName isKindOfClass:[NSString class]] && lyricUserName.length > 0) {
        [credits addObject:[NSString stringWithFormat:@"歌词：%@", lyricUserName]];
    }
    NSString *translatedUserName = dto.transUser.nickname;
    if ([translatedUserName isKindOfClass:[NSString class]] &&
        translatedUserName.length > 0) {
        [credits addObject:[NSString stringWithFormat:@"翻译：%@", translatedUserName]];
    }

    return [[SpotifyLyrics alloc]
        initWithLines:lines
       hasTimedLyrics:hasTimedLyrics
            creditText:credits.count > 0
                ? [credits componentsJoinedByString:@" · "]
                : nil];
}

- (BOOL)isCreditEntry:(NSDictionary<NSString *, id> *)entry {
    NSString *text = entry[@"text"];
    NSTimeInterval timestamp = [entry[@"timestamp"] doubleValue];
    if (text.length == 0 || timestamp > 20.0) {
        return NO;
    }
    NSString *normalized = [[text stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    if ([normalized rangeOfString:@":"].location == NSNotFound &&
        [normalized rangeOfString:@"："].location == NSNotFound) {
        return NO;
    }
    NSArray<NSString *> *markers = @[
        @"作词", @"作曲", @"编曲", @"制作人", @"和声", @"吉他", @"贝斯",
        @"鼓", @"录音", @"混音", @"母带", @"监制", @"出品", @"发行",
        @"统筹", @"企划", @"人声", @"弦乐", @"钢琴",
        @"producer", @"produced by", @"written by", @"lyrics", @"lyricist",
        @"composer", @"arranger", @"guitar", @"bass", @"drums", @"recording",
        @"mix", @"master", @"vocal", @"strings", @"piano"
    ];
    for (NSString *marker in markers) {
        if ([normalized hasPrefix:marker]) {
            return YES;
        }
    }
    return NO;
}

- (NSArray<NSDictionary<NSString *, id> *> *)timedEntriesFromLRC:(NSString *)LRC {
    if (LRC.length == 0) {
        return @[];
    }

    static NSRegularExpression *timestampExpression;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        timestampExpression = [NSRegularExpression
            regularExpressionWithPattern:@"\\[(\\d{1,3}):(\\d{1,2})(?:[.:](\\d{1,3}))?\\]"
                                 options:0
                                   error:nil];
    });

    NSMutableArray<NSDictionary<NSString *, id> *> *entries =
        [NSMutableArray array];
    NSArray<NSString *> *rawLines =
        [LRC componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *rawLine in rawLines) {
        NSArray<NSTextCheckingResult *> *matches =
            [timestampExpression matchesInString:rawLine
                                          options:0
                                            range:NSMakeRange(0, rawLine.length)];
        if (matches.count == 0) {
            continue;
        }
        NSTextCheckingResult *lastMatch = matches.lastObject;
        NSUInteger textStart = NSMaxRange(lastMatch.range);
        NSString *text = textStart < rawLine.length
            ? SpotifyLyricsTrimmedString([rawLine substringFromIndex:textStart])
            : @"";
        if (text.length == 0) {
            continue;
        }

        for (NSTextCheckingResult *match in matches) {
            NSInteger minutes = [[rawLine substringWithRange:[match rangeAtIndex:1]]
                integerValue];
            NSInteger seconds = [[rawLine substringWithRange:[match rangeAtIndex:2]]
                integerValue];
            NSRange fractionRange = [match rangeAtIndex:3];
            NSInteger milliseconds = 0;
            if (fractionRange.location != NSNotFound) {
                NSString *fraction = [rawLine substringWithRange:fractionRange];
                NSInteger fractionValue = fraction.integerValue;
                if (fraction.length == 1) {
                    milliseconds = fractionValue * 100;
                } else if (fraction.length == 2) {
                    milliseconds = fractionValue * 10;
                } else {
                    milliseconds = fractionValue;
                }
            }
            NSTimeInterval timestamp =
                (minutes * 60.0) + seconds + (milliseconds / 1000.0);
            NSNumber *millisecondsKey =
                @((long long)llround(timestamp * 1000.0));
            [entries addObject:@{
                @"timestamp" : @(timestamp),
                @"milliseconds" : millisecondsKey,
                @"text" : text
            }];
        }
    }
    return entries;
}

- (NSArray<SpotifyLyricLine *> *)linesFromTimedEntries:
    (NSArray<NSDictionary<NSString *, id> *> *)entries
                                          translationMap:
    (NSDictionary<NSNumber *, NSString *> *)translationMap {
    NSArray<NSDictionary<NSString *, id> *> *sortedEntries =
        [entries sortedArrayUsingComparator:
            ^NSComparisonResult(NSDictionary<NSString *, id> *first,
                                NSDictionary<NSString *, id> *second) {
        return [first[@"timestamp"] compare:second[@"timestamp"]];
    }];

    NSMutableArray<SpotifyLyricLine *> *lines = [NSMutableArray array];
    NSString *previousKey = nil;
    for (NSDictionary<NSString *, id> *entry in sortedEntries) {
        NSNumber *millisecondsKey = entry[@"milliseconds"];
        NSString *text = entry[@"text"];
        NSString *key = [NSString stringWithFormat:@"%@|%@",
            millisecondsKey, text];
        if ([key isEqualToString:previousKey ?: @""]) {
            continue;
        }
        previousKey = key;
        SpotifyLyricLine *line = [[SpotifyLyricLine alloc]
            initWithTimestamp:[entry[@"timestamp"] doubleValue]
                         text:text
                  translation:translationMap[millisecondsKey]];
        [lines addObject:line];
    }
    return lines;
}

- (NSArray<SpotifyLyricLine *> *)plainLinesFromText:(NSString *)text {
    if (text.length == 0) {
        return @[];
    }
    NSArray<NSString *> *rawLines =
        [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<SpotifyLyricLine *> *lines = [NSMutableArray array];
    for (NSString *rawLine in rawLines) {
        NSString *lineText = SpotifyLyricsTrimmedString(rawLine);
        if (lineText.length == 0) {
            continue;
        }
        if ([lineText hasPrefix:@"["] &&
            [lineText rangeOfString:@":"].location != NSNotFound) {
            continue;
        }
        [lines addObject:[[SpotifyLyricLine alloc]
            initWithTimestamp:0.0
                         text:lineText
                  translation:nil]];
    }
    return lines;
}

- (NSError *)errorWithCode:(SpotifyLyricsServiceErrorCode)code
                   message:(NSString *)message {
    return [NSError errorWithDomain:SpotifyLyricsServiceErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey : message}];
}

@end
