//
//  SpotifySearchCategoryModel.m
//  Spotify
//

#import "SpotifySearchCategoryModel.h"

@interface SpotifySearchCategoryModel ()

@property (nonatomic, strong) NSArray<NSDictionary<NSString *, id> *> *categories;

@end

@implementation SpotifySearchCategoryModel

- (instancetype)init {
    self = [super init];
    if (self) {
        _categories = @[
            @{@"title": @"流行", @"color": @0xE13300, @"palette": @3},
            @{@"title": @"播客", @"color": @0x006450, @"palette": @8},
            @{@"title": @"现场演出", @"color": @0x8400E7, @"palette": @1},
            @{@"title": @"为你打造", @"color": @0x1E3264, @"palette": @2},
            @{@"title": @"新歌发行", @"color": @0xE8115B, @"palette": @5},
            @{@"title": @"嘻哈", @"color": @0xD84000, @"palette": @0},
            @{@"title": @"心情", @"color": @0x148A08, @"palette": @7},
            @{@"title": @"独立", @"color": @0x608108, @"palette": @4},
            @{@"title": @"摇滚", @"color": @0xE91429, @"palette": @3},
            @{@"title": @"排行榜", @"color": @0x8D67AB, @"palette": @8},
            @{@"title": @"助眠", @"color": @0x1E3264, @"palette": @9},
            @{@"title": @"健身", @"color": @0x777777, @"palette": @6}
        ];
    }
    return self;
}

- (NSArray<NSDictionary<NSString *, id> *> *)categoriesMatchingQuery:(NSString *)query {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return self.categories;
    }

    NSMutableArray<NSDictionary<NSString *, id> *> *matches = [NSMutableArray array];
    for (NSDictionary<NSString *, id> *category in self.categories) {
        NSString *title = category[@"title"];
        if ([title rangeOfString:trimmed options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [matches addObject:category];
        }
    }
    return matches;
}

@end
