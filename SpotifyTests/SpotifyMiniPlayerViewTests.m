//
//  SpotifyMiniPlayerViewTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyMiniPlayerView.h"
#import "SpotifyPlayButton.h"

@interface SpotifyTestSwipeGestureRecognizer : UISwipeGestureRecognizer
@property (nonatomic, assign) UIGestureRecognizerState testingState;
@end

@implementation SpotifyTestSwipeGestureRecognizer

- (UIGestureRecognizerState)state {
    return self.testingState;
}

@end

@interface SpotifyMiniPlayerView (SpotifyTesting)

- (void)openSwipeRecognized:(UISwipeGestureRecognizer *)gesture;

@end

@interface SpotifyMiniPlayerViewTests : XCTestCase

@property (nonatomic, strong) SpotifyMiniPlayerView *miniPlayer;

@end

@implementation SpotifyMiniPlayerViewTests

- (void)setUp {
    [super setUp];
    self.miniPlayer =
        [[SpotifyMiniPlayerView alloc] initWithFrame:CGRectMake(0.0, 0.0, 343.0, 64.0)];
    [self.miniPlayer layoutIfNeeded];
}

- (void)tearDown {
    self.miniPlayer = nil;
    [super tearDown];
}

- (void)test_openLayer_coversWholeMiniPlayerAndStaysBelowButtons {
    UIButton *openButton = [self.miniPlayer valueForKey:@"openButton"];
    SpotifyPlayButton *playButton = [self.miniPlayer valueForKey:@"playButton"];
    UIButton *likeButton = [self.miniPlayer valueForKey:@"likeButton"];

    XCTAssertTrue(CGRectEqualToRect(openButton.frame, self.miniPlayer.bounds));
    XCTAssertLessThan([self.miniPlayer.subviews indexOfObject:openButton],
                      [self.miniPlayer.subviews indexOfObject:playButton]);
    XCTAssertLessThan([self.miniPlayer.subviews indexOfObject:openButton],
                      [self.miniPlayer.subviews indexOfObject:likeButton]);
}

- (void)test_openButton_invokesOpenPlayerBlock {
    UIButton *openButton = [self.miniPlayer valueForKey:@"openButton"];
    __block NSInteger openCount = 0;
    self.miniPlayer.openPlayerBlock = ^{
        openCount++;
    };

    [openButton sendActionsForControlEvents:UIControlEventTouchUpInside];

    XCTAssertEqual(openCount, 1);
}

- (void)test_upSwipe_invokesOpenPlayerBlock {
    __block NSInteger openCount = 0;
    self.miniPlayer.openPlayerBlock = ^{
        openCount++;
    };
    SpotifyTestSwipeGestureRecognizer *gesture =
        [[SpotifyTestSwipeGestureRecognizer alloc] initWithTarget:nil action:nil];
    gesture.testingState = UIGestureRecognizerStateEnded;

    [self.miniPlayer openSwipeRecognized:gesture];

    XCTAssertEqual(openCount, 1);
}

- (void)test_upSwipeRecognizer_isInstalled {
    UISwipeGestureRecognizer *upSwipe = nil;
    for (UIGestureRecognizer *gesture in self.miniPlayer.gestureRecognizers) {
        if ([gesture isKindOfClass:[UISwipeGestureRecognizer class]] &&
            (((UISwipeGestureRecognizer *)gesture).direction &
             UISwipeGestureRecognizerDirectionUp) != 0) {
            upSwipe = (UISwipeGestureRecognizer *)gesture;
            break;
        }
    }
    XCTAssertNotNil(upSwipe);
}

- (void)test_trialPreviewBadge_togglesVisibilityWithoutAffectingOpenLayer {
    UILabel *trialBadgeLabel = [self.miniPlayer valueForKey:@"trialBadgeLabel"];
    UIButton *openButton = [self.miniPlayer valueForKey:@"openButton"];
    XCTAssertNotNil(trialBadgeLabel);
    XCTAssertTrue(trialBadgeLabel.hidden);

    [self.miniPlayer setTrialPreview:YES];
    XCTAssertFalse(trialBadgeLabel.hidden);
    XCTAssertEqualObjects(trialBadgeLabel.text, @"试听");
    XCTAssertEqual([self.miniPlayer.subviews indexOfObject:openButton], 0);

    [self.miniPlayer setTrialPreview:NO];
    XCTAssertTrue(trialBadgeLabel.hidden);
}

@end
