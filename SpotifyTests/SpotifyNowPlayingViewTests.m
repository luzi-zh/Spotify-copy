//
//  SpotifyNowPlayingViewTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyLyricLine.h"
#import "SpotifyLyrics.h"
#import "SpotifyLyricsPreviewCardView.h"
#import "SpotifyNowPlayingView.h"

@interface SpotifyNowPlayingViewTests : XCTestCase
@end

@implementation SpotifyNowPlayingViewTests

- (void)test_smallHeightLayout_keepsTransportVisibleAndScrollableContentAbove {
    SpotifyNowPlayingView *view =
        [[SpotifyNowPlayingView alloc] initWithFrame:CGRectMake(0.0, 0.0, 844.0, 390.0)];
    [view layoutIfNeeded];
    UIView *transportView = [view valueForKey:@"transportView"];
    UIScrollView *scrollView = [view valueForKey:@"scrollView"];

    XCTAssertGreaterThanOrEqual(transportView.frame.origin.y, 0.0);
    XCTAssertLessThanOrEqual(CGRectGetMaxY(transportView.frame), 390.0);
    XCTAssertLessThanOrEqual(CGRectGetMaxY(scrollView.frame),
                             CGRectGetMinY(transportView.frame));
    XCTAssertGreaterThan(scrollView.contentSize.height, scrollView.bounds.size.height);
}

- (void)test_dismissGesture_allowedOnlyWhenScrollViewIsAtTop {
    SpotifyNowPlayingView *view =
        [[SpotifyNowPlayingView alloc] initWithFrame:CGRectMake(0.0, 0.0, 390.0, 844.0)];
    [view layoutIfNeeded];
    UIScrollView *scrollView = [view valueForKey:@"scrollView"];
    scrollView.contentOffset = CGPointMake(0.0, 0.0);

    XCTAssertTrue(view.canBeginDismissGesture);

    scrollView.contentOffset = CGPointMake(0.0, 120.0);
    XCTAssertFalse(view.canBeginDismissGesture);
}

- (void)test_lyricsPreviewCard_displaysActiveLinesAndTriggersLyricsBlockOnTap {
    SpotifyNowPlayingView *view =
        [[SpotifyNowPlayingView alloc] initWithFrame:CGRectMake(0.0, 0.0, 390.0, 844.0)];
    [view layoutIfNeeded];

    UIView *metadataView = [view valueForKey:@"metadataView"];
    SpotifyLyricsPreviewCardView *card = [view valueForKey:@"lyricsPreviewCard"];
    XCTAssertNotNil(card);
    XCTAssertGreaterThan(CGRectGetMinY(card.frame), CGRectGetMaxY(metadataView.frame));

    NSArray<SpotifyLyricLine *> *lines = @[
        [[SpotifyLyricLine alloc] initWithTimestamp:1.0 text:@"第一句" translation:nil],
        [[SpotifyLyricLine alloc] initWithTimestamp:5.0 text:@"第二句" translation:@"Line 2"],
        [[SpotifyLyricLine alloc] initWithTimestamp:10.0 text:@"第三句" translation:nil],
        [[SpotifyLyricLine alloc] initWithTimestamp:15.0 text:@"第四句" translation:nil]
    ];
    SpotifyLyrics *lyrics = [[SpotifyLyrics alloc] initWithLines:lines
                                                  hasTimedLyrics:YES
                                                      creditText:nil];
    [view updateLyrics:lyrics activeLineIndex:1 animated:NO];

    UILabel *primaryLabel = [card valueForKey:@"primaryLineLabel"];
    UILabel *translationLabel = [card valueForKey:@"translationLabel"];
    UILabel *secondLabel = [card valueForKey:@"secondLineLabel"];
    UILabel *thirdLabel = [card valueForKey:@"thirdLineLabel"];
    XCTAssertEqualObjects(primaryLabel.text, @"第二句");
    XCTAssertFalse(translationLabel.hidden);
    XCTAssertEqualObjects(translationLabel.text, @"Line 2");
    XCTAssertEqualObjects(secondLabel.text, @"第三句");
    XCTAssertEqualObjects(thirdLabel.text, @"第四句");

    __block BOOL openedLyrics = NO;
    view.lyricsBlock = ^{
        openedLyrics = YES;
    };
    [card sendActionsForControlEvents:UIControlEventTouchUpInside];
    XCTAssertTrue(openedLyrics);
}

- (void)test_trialPreviewBadge_showsAndHidesInMetadataView {
    SpotifyNowPlayingView *view =
        [[SpotifyNowPlayingView alloc] initWithFrame:CGRectMake(0.0, 0.0, 390.0, 844.0)];
    [view layoutIfNeeded];

    UIView *metadataView = [view valueForKey:@"metadataView"];
    UILabel *trialBadgeLabel = [metadataView valueForKey:@"trialBadgeLabel"];
    XCTAssertNotNil(trialBadgeLabel);
    XCTAssertTrue(trialBadgeLabel.hidden);

    [view updateTrialPreview:YES duration:30.0];
    XCTAssertFalse(trialBadgeLabel.hidden);
    XCTAssertEqualObjects(trialBadgeLabel.text, @"试听 30s");

    [view updateTrialPreview:NO duration:0.0];
    XCTAssertTrue(trialBadgeLabel.hidden);
}

@end
