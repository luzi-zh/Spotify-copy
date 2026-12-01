//
//  SpotifyTheme.m
//  Spotify
//

#import "SpotifyTheme.h"

NSNotificationName const SpotifyThemeDidChangeNotification =
    @"SpotifyThemeDidChangeNotification";

static NSString * const SpotifyThemeAppearanceDefaultsKey =
    @"SpotifyAccountAppearanceMode";

@implementation SpotifyTheme

+ (UIColor *)dynamicColorWithDark:(UIColor *)darkColor
                            light:(UIColor *)lightColor {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traitCollection) {
        if (traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight) {
            return lightColor;
        }
        if (traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark) {
            return darkColor;
        }
        return [self isLightAppearance] ? lightColor : darkColor;
    }];
}

+ (UIColor *)background {
    return [self dynamicColorWithDark:[self colorWithHex:0x121212 alpha:1.0]
                                light:[self colorWithHex:0xFFFFFF alpha:1.0]];
}

+ (UIColor *)surface {
    return [self dynamicColorWithDark:[self colorWithHex:0x181818 alpha:1.0]
                                light:[self colorWithHex:0xF6F6F7 alpha:1.0]];
}

+ (UIColor *)elevatedSurface {
    return [self dynamicColorWithDark:[self colorWithHex:0x202022 alpha:1.0]
                                light:[self colorWithHex:0xF2F2F4 alpha:1.0]];
}

+ (UIColor *)subtleSurface {
    return [self dynamicColorWithDark:[self colorWithHex:0x2A2A2D alpha:1.0]
                                light:[self colorWithHex:0xEAEAEF alpha:1.0]];
}

+ (UIColor *)separator {
    return [self dynamicColorWithDark:[UIColor colorWithWhite:1.0 alpha:0.08]
                                light:[UIColor colorWithWhite:0.0 alpha:0.08]];
}

+ (UIColor *)primaryText {
    return [self dynamicColorWithDark:[self colorWithHex:0xFFFFFF alpha:1.0]
                                light:[self colorWithHex:0x111113 alpha:1.0]];
}

+ (UIColor *)secondaryText {
    return [self dynamicColorWithDark:[self colorWithHex:0xB3B3B3 alpha:1.0]
                                light:[self colorWithHex:0x606066 alpha:1.0]];
}

+ (UIColor *)tertiaryText {
    return [self dynamicColorWithDark:[self colorWithHex:0x7A7A7A alpha:1.0]
                                light:[self colorWithHex:0x8E8E93 alpha:1.0]];
}

+ (UIColor *)brandGreen {
    return [self dynamicColorWithDark:[self colorWithHex:0x1ED760 alpha:1.0]
                                light:[self colorWithHex:0x18A94B alpha:1.0]];
}

+ (UIColor *)brandGreenPressed {
    return [self dynamicColorWithDark:[self colorWithHex:0x1DB954 alpha:1.0]
                                light:[self colorWithHex:0x148F3F alpha:1.0]];
}

+ (UIColor *)destructiveText {
    return [self dynamicColorWithDark:[self colorWithHex:0xFF6B6B alpha:1.0]
                                light:[self colorWithHex:0xD93025 alpha:1.0]];
}

+ (SpotifyAppearanceMode)appearanceMode {
    NSInteger raw = [[NSUserDefaults standardUserDefaults]
        integerForKey:SpotifyThemeAppearanceDefaultsKey];
    return raw == SpotifyAppearanceModeLight
        ? SpotifyAppearanceModeLight
        : SpotifyAppearanceModeDark;
}

+ (void)setAppearanceMode:(SpotifyAppearanceMode)appearanceMode {
    NSInteger value = appearanceMode == SpotifyAppearanceModeLight
        ? SpotifyAppearanceModeLight
        : SpotifyAppearanceModeDark;
    [[NSUserDefaults standardUserDefaults]
        setInteger:value
            forKey:SpotifyThemeAppearanceDefaultsKey];
    [self applyAppearanceToApplication];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyThemeDidChangeNotification
                      object:self];
}

+ (BOOL)isLightAppearance {
    return [self appearanceMode] == SpotifyAppearanceModeDark;
}

+ (UIUserInterfaceStyle)preferredUserInterfaceStyle {
    return [self isLightAppearance]
        ? UIUserInterfaceStyleLight
        : UIUserInterfaceStyleDark;
}

+ (UIStatusBarStyle)preferredStatusBarStyle {
    return [self isLightAppearance]
        ? UIStatusBarStyleDarkContent
        : UIStatusBarStyleLightContent;
}

+ (void)updateStatusBarInController:(nullable UIViewController *)controller {
    if (controller == nil) {
        return;
    }
    [controller setNeedsStatusBarAppearanceUpdate];
    for (UIViewController *child in controller.childViewControllers) {
        [self updateStatusBarInController:child];
    }
    if (controller.presentedViewController != nil) {
        [self updateStatusBarInController:controller.presentedViewController];
    }
}

+ (void)applyAppearanceToApplication {
    UIUserInterfaceStyle style = [self preferredUserInterfaceStyle];
    UIApplication *application = UIApplication.sharedApplication;
    if (application == nil) {
        return;
    }
    for (UIScene *scene in application.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        for (UIWindow *window in windowScene.windows) {
            window.overrideUserInterfaceStyle = style;
            [self updateStatusBarInController:window.rootViewController];
        }
    }
}

+ (UIColor *)colorWithHex:(uint32_t)hex alpha:(CGFloat)alpha {
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0
                           green:((hex >> 8) & 0xFF) / 255.0
                            blue:(hex & 0xFF) / 255.0
                           alpha:alpha];
}

+ (UIFont *)fontOfSize:(CGFloat)size weight:(UIFontWeight)weight {
    return [UIFont systemFontOfSize:size weight:weight];
}

+ (UIImage *)symbolNamed:(NSString *)name
                    size:(CGFloat)size
                  weight:(UIImageSymbolWeight)weight {
    UIImageSymbolConfiguration *configuration =
        [UIImageSymbolConfiguration configurationWithPointSize:size weight:weight];
    return [UIImage systemImageNamed:name withConfiguration:configuration];
}

+ (NSArray<UIColor *> *)paletteForIndex:(NSInteger)index {
    NSArray<NSArray<NSNumber *> *> *palettes = @[
        @[@0xA85832, @0x6F331E, @0x24130D],
        @[@0x4B447A, @0x312C54, @0x151422],
        @[@0x2D5F4E, @0x1E4237, @0x0E1D18],
        @[@0x8A3B4B, @0x5C2430, @0x210F14],
        @[@0x36597D, @0x233B54, @0x111A24],
        @[@0x9E7538, @0x6B4D22, @0x22190D],
        @[@0x2A5B63, @0x1C3E44, @0x0E1B1E],
        @[@0x6E425D, @0x492B3E, @0x1B1218],
        @[@0x5C633B, @0x3E4326, @0x181A10],
        @[@0x4A5159, @0x2F343B, @0x141619]
    ];

    NSInteger safeIndex = labs(index) % palettes.count;
    NSArray<NSNumber *> *hexValues = palettes[safeIndex];
    return @[
        [self colorWithHex:hexValues[0].unsignedIntValue alpha:1.0],
        [self colorWithHex:hexValues[1].unsignedIntValue alpha:1.0],
        [self colorWithHex:hexValues[2].unsignedIntValue alpha:1.0]
    ];
}

+ (NSArray<UIColor *> *)dimmmedPaletteForIndex:(NSInteger)index {
    NSArray<UIColor *> *palette = [self paletteForIndex:index];
    return @[
        [palette[0] colorWithAlphaComponent:0.52],
        [palette[1] colorWithAlphaComponent:0.28],
        [self background]
    ];
}

@end
