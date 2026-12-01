//
//  SpotifyPlaybackTransportViewTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyPlaybackTransportView.h"

@interface SpotifyPlaybackTransportView (SpotifyTesting)

- (void)progressChanged:(UISlider *)sender;
- (void)progressTouchDown:(id)sender;
- (void)progressTouchUpInside:(id)sender;
- (void)progressTouchUpOutside:(id)sender;
- (void)handleProgressTapAtPoint:(CGPoint)point;

@end

@interface SpotifyPlaybackTransportViewTests : XCTestCase

@property (nonatomic, strong) SpotifyPlaybackTransportView *transportView;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UILabel *currentTimeLabel;
@property (nonatomic, strong) UILabel *remainingTimeLabel;

@end

@implementation SpotifyPlaybackTransportViewTests

- (void)setUp {
    [super setUp];
    self.transportView =
        [[SpotifyPlaybackTransportView alloc] initWithFrame:CGRectMake(0.0, 0.0, 320.0, 180.0)];
    self.slider = [self.transportView valueForKey:@"progressSlider"];
    self.currentTimeLabel = [self.transportView valueForKey:@"currentTimeLabel"];
    self.remainingTimeLabel = [self.transportView valueForKey:@"remainingTimeLabel"];
}

- (void)tearDown {
    self.transportView = nil;
    self.slider = nil;
    self.currentTimeLabel = nil;
    self.remainingTimeLabel = nil;
    [super tearDown];
}

- (void)test_scrubbing_updatesLabelsWithoutCommittingUntilTouchUp {
    __block NSInteger commitCount = 0;
    __block CGFloat committedProgress = -1.0;
    self.transportView.progressBlock = ^(CGFloat progress) {
        commitCount++;
        committedProgress = progress;
    };
    [self.transportView updateProgress:60.0 duration:240.0];
    [self.transportView progressTouchDown:self.slider];

    self.slider.value = 0.25f;
    [self.transportView progressChanged:self.slider];
    [self.transportView updateProgress:120.0 duration:240.0];

    XCTAssertTrue(self.transportView.isScrubbing);
    XCTAssertEqual(commitCount, 0);
    XCTAssertEqualWithAccuracy(self.slider.value, 0.25f, 0.001f);
    XCTAssertEqualObjects(self.currentTimeLabel.text, @"1:00");
    XCTAssertEqualObjects(self.remainingTimeLabel.text, @"-3:00");

    [self.transportView progressTouchUpOutside:self.slider];

    XCTAssertFalse(self.transportView.isScrubbing);
    XCTAssertEqual(commitCount, 1);
    XCTAssertEqualWithAccuracy(committedProgress, 0.25f, 0.001f);
}

- (void)test_accessibilityAdjustment_withoutScrubbing_commitsImmediately {
    __block CGFloat committedProgress = -1.0;
    self.transportView.progressBlock = ^(CGFloat progress) {
        committedProgress = progress;
    };
    [self.transportView updateProgress:30.0 duration:180.0];

    self.slider.value = 0.5f;
    [self.transportView progressChanged:self.slider];

    XCTAssertFalse(self.transportView.isScrubbing);
    XCTAssertEqualWithAccuracy(committedProgress, 0.5f, 0.001f);
}

- (void)test_progressAccessibilityValue_containsPlayedAndTotalTime {
    [self.transportView updateProgress:45.0 duration:180.0];

    XCTAssertEqualObjects(self.slider.accessibilityLabel, @"播放进度");
    XCTAssertTrue([self.slider.accessibilityValue containsString:@"已播放 0:45"]);
    XCTAssertTrue([self.slider.accessibilityValue containsString:@"总时长 3:00"]);
}

- (void)test_shareDisabled_hidesShareButton {
    UIButton *shareButton = [self.transportView valueForKey:@"shareButton"];

    [self.transportView setShareEnabled:NO];

    XCTAssertTrue(shareButton.hidden);
    XCTAssertFalse(shareButton.enabled);
}

- (void)test_tapOnProgressTrack_jumpsSliderUpdatesLabelsAndCommitsOnce {
    [self.transportView layoutIfNeeded];
    __block NSInteger commitCount = 0;
    __block CGFloat committedProgress = -1.0;
    self.transportView.progressBlock = ^(CGFloat progress) {
        commitCount++;
        committedProgress = progress;
    };
    [self.transportView updateProgress:30.0 duration:240.0];

    CGRect trackRect = [self.slider trackRectForBounds:self.slider.bounds];
    CGPoint tapPoint = CGPointMake(CGRectGetMinX(trackRect) + CGRectGetWidth(trackRect) * 0.75,
                                   CGRectGetMidY(trackRect));
    [self.transportView handleProgressTapAtPoint:tapPoint];

    XCTAssertFalse(self.transportView.isScrubbing);
    XCTAssertEqual(commitCount, 1);
    XCTAssertEqualWithAccuracy(committedProgress, 0.75, 0.01);
    XCTAssertEqualWithAccuracy(self.slider.value, 0.75f, 0.01f);
    XCTAssertEqualObjects(self.currentTimeLabel.text, @"3:00");
    XCTAssertEqualObjects(self.remainingTimeLabel.text, @"-1:00");
}

- (void)test_bottomActions_doesNotContainLyricsButton {
    NSMutableArray<UIView *> *queue = [NSMutableArray arrayWithObject:self.transportView];
    BOOL foundLyricsButton = NO;
    BOOL foundQueueButton = NO;
    while (queue.count > 0) {
        UIView *current = queue.firstObject;
        [queue removeObjectAtIndex:0];
        if ([current isKindOfClass:[UIButton class]]) {
            if ([current.accessibilityLabel isEqualToString:@"查看歌词"]) {
                foundLyricsButton = YES;
            }
            if ([current.accessibilityLabel isEqualToString:@"查看播放队列"]) {
                foundQueueButton = YES;
            }
        }
        [queue addObjectsFromArray:current.subviews];
    }

    XCTAssertFalse(foundLyricsButton);
    XCTAssertTrue(foundQueueButton);
}

@end
