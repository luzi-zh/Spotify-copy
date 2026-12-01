//
//  SpotifyAvatarStoreTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyAvatarStore.h"
#import "SpotifySessionManager.h"

@interface SpotifyAvatarStoreTests : XCTestCase

@property (nonatomic, strong) NSURL *tempDirectoryURL;
@property (nonatomic, strong) SpotifyAvatarStore *store;
@property (nonatomic, strong, nullable) UIImage *previousSessionAvatar;

@end

@implementation SpotifyAvatarStoreTests

- (void)setUp {
    [super setUp];
    NSString *folderName =
        [NSString stringWithFormat:@"SpotifyAvatarTests-%@", NSUUID.UUID.UUIDString];
    self.tempDirectoryURL =
        [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:folderName]
                   isDirectory:YES];
    self.store = [[SpotifyAvatarStore alloc] initWithDirectoryURL:self.tempDirectoryURL];
    self.previousSessionAvatar = [SpotifySessionManager sharedManager].customAvatarImage;
}

- (void)tearDown {
    [[SpotifySessionManager sharedManager] updateAvatarImage:self.previousSessionAvatar];
    if (self.tempDirectoryURL != nil) {
        [[NSFileManager defaultManager] removeItemAtURL:self.tempDirectoryURL error:nil];
    }
    self.store = nil;
    [super tearDown];
}

- (UIImage *)imageWithSize:(CGSize)size color:(UIColor *)color {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1.0;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        [context fillRect:CGRectMake(0.0, 0.0, size.width, size.height)];
    }];
}

- (void)test_normalizedSquareAvatar_centerCropsAndBoundsDimension {
    UIImage *wide = [self imageWithSize:CGSizeMake(800.0, 400.0) color:UIColor.systemBlueColor];
    UIImage *normalized = [SpotifyAvatarStore normalizedSquareAvatarFromImage:wide
                                                                 maxDimension:360.0];
    XCTAssertEqualWithAccuracy(normalized.size.width, 360.0, 0.5);
    XCTAssertEqualWithAccuracy(normalized.size.height, 360.0, 0.5);

    UIImage *small = [self imageWithSize:CGSizeMake(240.0, 120.0) color:UIColor.systemGreenColor];
    UIImage *normalizedSmall =
        [SpotifyAvatarStore normalizedSquareAvatarFromImage:small maxDimension:360.0];
    XCTAssertEqualWithAccuracy(normalizedSmall.size.width, 120.0, 0.5);
    XCTAssertEqualWithAccuracy(normalizedSmall.size.height, 120.0, 0.5);
}

- (void)test_saveAndRemoveAvatar_persistsOnDiskAndIsolatesAccounts {
    XCTestExpectation *saveNotification =
        [self expectationForNotification:SpotifyAvatarDidChangeNotification
                                  object:self.store
                                 handler:nil];

    UIImage *avatar = [self imageWithSize:CGSizeMake(500.0, 500.0) color:UIColor.systemOrangeColor];
    XCTAssertTrue([self.store saveAvatarImage:avatar forAccount:@"user-a@example.com"]);
    [self waitForExpectations:@[saveNotification] timeout:1.0];

    SpotifyAvatarStore *reloadedStore =
        [[SpotifyAvatarStore alloc] initWithDirectoryURL:self.tempDirectoryURL];
    UIImage *loadedA = [reloadedStore avatarImageForAccount:@"user-a@example.com"];
    XCTAssertNotNil(loadedA);
    XCTAssertEqualWithAccuracy(loadedA.size.width, 360.0, 0.5);
    XCTAssertNil([reloadedStore avatarImageForAccount:@"user-b@example.com"]);

    XCTestExpectation *removeNotification =
        [self expectationForNotification:SpotifyAvatarDidChangeNotification
                                  object:reloadedStore
                                 handler:nil];
    [reloadedStore removeAvatarImageForAccount:@"user-a@example.com"];
    [self waitForExpectations:@[removeNotification] timeout:1.0];
    XCTAssertNil([reloadedStore avatarImageForAccount:@"user-a@example.com"]);
}

- (void)test_sessionManagerUpdateAvatarImage_updatesCustomAvatarAndNotifies {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    UIImage *avatar = [self imageWithSize:CGSizeMake(200.0, 200.0) color:UIColor.systemTealColor];

    XCTestExpectation *setNotification =
        [self expectationForNotification:SpotifySessionDidChangeNotification
                                  object:session
                                 handler:nil];
    [session updateAvatarImage:avatar];
    [self waitForExpectations:@[setNotification] timeout:1.0];
    XCTAssertNotNil(session.customAvatarImage);

    XCTestExpectation *clearNotification =
        [self expectationForNotification:SpotifySessionDidChangeNotification
                                  object:session
                                 handler:nil];
    [session updateAvatarImage:nil];
    [self waitForExpectations:@[clearNotification] timeout:1.0];
    XCTAssertNil(session.customAvatarImage);
}

@end
