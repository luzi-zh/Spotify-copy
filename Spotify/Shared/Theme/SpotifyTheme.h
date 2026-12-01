//
//  SpotifyTheme.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifyThemeDidChangeNotification;

typedef NS_ENUM(NSInteger, SpotifyAppearanceMode) {
    SpotifyAppearanceModeDark = 0,
    SpotifyAppearanceModeLight = 1
};

@interface SpotifyTheme : NSObject

+ (UIColor *)background;
+ (UIColor *)surface;
+ (UIColor *)elevatedSurface;
+ (UIColor *)subtleSurface;
+ (UIColor *)separator;
+ (UIColor *)primaryText;
+ (UIColor *)secondaryText;
+ (UIColor *)tertiaryText;
+ (UIColor *)brandGreen;
+ (UIColor *)brandGreenPressed;
+ (UIColor *)destructiveText;

+ (SpotifyAppearanceMode)appearanceMode;
+ (void)setAppearanceMode:(SpotifyAppearanceMode)appearanceMode;
+ (BOOL)isLightAppearance;
+ (UIUserInterfaceStyle)preferredUserInterfaceStyle;
+ (UIStatusBarStyle)preferredStatusBarStyle;
+ (void)applyAppearanceToApplication;

+ (UIColor *)colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha;
+ (UIFont *)fontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIImage *)symbolNamed:(NSString *)name
                    size:(CGFloat)size
                  weight:(UIImageSymbolWeight)weight;
+ (NSArray<UIColor *> *)paletteForIndex:(NSInteger)index;
+ (NSArray<UIColor *> *)dimmmedPaletteForIndex:(NSInteger)index;

@end

NS_ASSUME_NONNULL_END
