//
//  SpotifyAccountSettingSection.m
//  Spotify
//

#import "SpotifyAccountSettingSection.h"

@interface SpotifyAccountSettingSection ()

@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSArray<SpotifyAccountSettingItem *> *items;

@end

@implementation SpotifyAccountSettingSection

+ (instancetype)sectionWithTitle:(NSString *)title
                           items:(NSArray<SpotifyAccountSettingItem *> *)items {
    SpotifyAccountSettingSection *section = [[self alloc] init];
    section.title = title;
    section.items = items;
    return section;
}

@end
