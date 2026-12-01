//
//  SpotifyAccountSettingSection.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyAccountSettingItem.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountSettingSection : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSArray<SpotifyAccountSettingItem *> *items;

+ (instancetype)sectionWithTitle:(NSString *)title
                           items:(NSArray<SpotifyAccountSettingItem *> *)items;

@end

NS_ASSUME_NONNULL_END
