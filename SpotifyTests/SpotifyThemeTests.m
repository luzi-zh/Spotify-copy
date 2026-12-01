//
//  SpotifyThemeTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyTheme.h"

static NSString * const SpotifyThemeTestAppearanceDefaultsKey =
    @"SpotifyAccountAppearanceMode";

@interface SpotifyThemeTests : XCTestCase

@property (nonatomic, strong, nullable) NSNumber *previousAppearanceValue;

@end

@implementation SpotifyThemeTests

- (void)setUp {
    [super setUp];
    id existing = [[NSUserDefaults standardUserDefaults]
        objectForKey:SpotifyThemeTestAppearanceDefaultsKey];
    if ([existing isKindOfClass:[NSNumber class]]) {
        self.previousAppearanceValue = existing;
    }
    [[NSUserDefaults standardUserDefaults]
        removeObjectForKey:SpotifyThemeTestAppearanceDefaultsKey];
}

- (void)tearDown {
    if (self.previousAppearanceValue != nil) {
        [[NSUserDefaults standardUserDefaults]
            setInteger:self.previousAppearanceValue.integerValue
                forKey:SpotifyThemeTestAppearanceDefaultsKey];
    } else {
        [[NSUserDefaults standardUserDefaults]
            removeObjectForKey:SpotifyThemeTestAppearanceDefaultsKey];
    }
    [SpotifyTheme applyAppearanceToApplication];
    [super tearDown];
}

- (void)test_defaultAppearance_isDarkWithLightStatusBarAndDarkPalette {
    XCTAssertEqual([SpotifyTheme appearanceMode], SpotifyAppearanceModeDark);
    XCTAssertFalse([SpotifyTheme isLightAppearance]);
    XCTAssertEqual([SpotifyTheme preferredUserInterfaceStyle], UIUserInterfaceStyleDark);
    XCTAssertEqual([SpotifyTheme preferredStatusBarStyle], UIStatusBarStyleLightContent);

    UITraitCollection *darkTraits =
        [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleDark];
    UIColor *bg = [[SpotifyTheme background] resolvedColorWithTraitCollection:darkTraits];
    UIColor *text = [[SpotifyTheme primaryText] resolvedColorWithTraitCollection:darkTraits];

    CGFloat r = 0, g = 0, b = 0, a = 0;
    XCTAssertTrue([bg getRed:&r green:&g blue:&b alpha:&a]);
    XCTAssertEqualWithAccuracy(r, 0x12 / 255.0, 0.005);
    XCTAssertEqualWithAccuracy(g, 0x12 / 255.0, 0.005);
    XCTAssertEqualWithAccuracy(b, 0x12 / 255.0, 0.005);

    XCTAssertTrue([text getRed:&r green:&g blue:&b alpha:&a]);
    XCTAssertEqualWithAccuracy(r, 1.0, 0.005);
    XCTAssertEqualWithAccuracy(g, 1.0, 0.005);
    XCTAssertEqualWithAccuracy(b, 1.0, 0.005);
}

- (void)test_settingLightAppearance_persistsPostsNotificationAndResolvesWhitePalette {
    XCTestExpectation *notificationExpectation =
        [self expectationForNotification:SpotifyThemeDidChangeNotification
                                  object:[SpotifyTheme class]
                                 handler:nil];

    [SpotifyTheme setAppearanceMode:SpotifyAppearanceModeLight];

    [self waitForExpectations:@[notificationExpectation] timeout:1.0];
    XCTAssertEqual([SpotifyTheme appearanceMode], SpotifyAppearanceModeLight);
    XCTAssertTrue([SpotifyTheme isLightAppearance]);
    XCTAssertEqual([SpotifyTheme preferredUserInterfaceStyle], UIUserInterfaceStyleLight);
    XCTAssertEqual([SpotifyTheme preferredStatusBarStyle], UIStatusBarStyleDarkContent);
    XCTAssertEqual([[NSUserDefaults standardUserDefaults]
                       integerForKey:SpotifyThemeTestAppearanceDefaultsKey],
                   SpotifyAppearanceModeLight);

    UITraitCollection *lightTraits =
        [UITraitCollection traitCollectionWithUserInterfaceStyle:UIUserInterfaceStyleLight];
    UIColor *bg = [[SpotifyTheme background] resolvedColorWithTraitCollection:lightTraits];
    UIColor *text = [[SpotifyTheme primaryText] resolvedColorWithTraitCollection:lightTraits];

    CGFloat r = 0, g = 0, b = 0, a = 0;
    XCTAssertTrue([bg getRed:&r green:&g blue:&b alpha:&a]);
    XCTAssertEqualWithAccuracy(r, 1.0, 0.005);
    XCTAssertEqualWithAccuracy(g, 1.0, 0.005);
    XCTAssertEqualWithAccuracy(b, 1.0, 0.005);

    XCTAssertTrue([text getRed:&r green:&g blue:&b alpha:&a]);
    XCTAssertEqualWithAccuracy(r, 0x11 / 255.0, 0.005);
    XCTAssertEqualWithAccuracy(g, 0x11 / 255.0, 0.005);
    XCTAssertEqualWithAccuracy(b, 0x13 / 255.0, 0.005);
}

@end
