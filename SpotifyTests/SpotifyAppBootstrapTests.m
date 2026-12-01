//
//  SpotifyAppBootstrapTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import <UIKit/UIKit.h>
#import "SceneDelegate.h"
#import "SpotifyLaunchConfiguration.h"
#import "ViewController.h"

@interface SpotifyAppBootstrapTests : XCTestCase
@end

@implementation SpotifyAppBootstrapTests

- (void)test_sceneDelegateBuildsWindowAndRootViewControllerInCode {
    UIWindowScene *connectedWindowScene = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            connectedWindowScene = (UIWindowScene *)scene;
            break;
        }
    }

    XCTAssertNotNil(connectedWindowScene);
    XCTAssertTrue([connectedWindowScene.delegate isKindOfClass:[SceneDelegate class]]);

    SceneDelegate *sceneDelegate = (SceneDelegate *)connectedWindowScene.delegate;
    XCTAssertNotNil(sceneDelegate.window);
    XCTAssertTrue(sceneDelegate.window.isKeyWindow || sceneDelegate.window.windowScene == connectedWindowScene);
    XCTAssertTrue([sceneDelegate.window.rootViewController isKindOfClass:[ViewController class]]);
}

- (void)test_infoPlistOmitsStoryboardAndCustomSceneOrAPIConfiguration {
    NSBundle *mainBundle = [NSBundle mainBundle];

    XCTAssertNil([mainBundle objectForInfoDictionaryKey:@"UIMainStoryboardFile"]);
    XCTAssertNil([mainBundle objectForInfoDictionaryKey:@"SpotifyAPIBaseURL"]);
    XCTAssertNil([mainBundle objectForInfoDictionaryKey:@"SpotifyDeviceAPIBaseURL"]);

    NSDictionary *sceneManifest =
        [mainBundle objectForInfoDictionaryKey:@"UIApplicationSceneManifest"];
    XCTAssertNotNil(sceneManifest);
    XCTAssertNil(sceneManifest[@"UISceneConfigurations"]);

    XCTAssertEqualObjects([mainBundle objectForInfoDictionaryKey:@"CFBundleDevelopmentRegion"],
                          @"zh-Hans");
}

- (void)test_launchConfigurationProvidesAPIBaseURLInCode {
    NSString *baseURL = [SpotifyLaunchConfiguration apiBaseURLString];
    XCTAssertGreaterThan(baseURL.length, 0);

    NSString *envURL = [NSProcessInfo processInfo].environment[@"SPOTIFY_API_BASE_URL"];
    if (envURL.length > 0) {
        XCTAssertEqualObjects(baseURL, envURL);
    } else {
        XCTAssertEqualObjects(baseURL, @"http://localhost:3000");
    }
}

@end
