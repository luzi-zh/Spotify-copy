//
//  SpotifyNowPlayingView.m
//  Spotify
//

#import "SpotifyNowPlayingView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyLyrics.h"
#import "SpotifyLyricsPreviewCardView.h"
#import "SpotifyNowPlayingHeaderView.h"
#import "SpotifyNowPlayingMetadataView.h"
#import "SpotifyPlaybackTransportView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyNowPlayingView ()

@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UIView *artworkContainer;
@property (nonatomic, strong) SpotifyNowPlayingMetadataView *metadataView;
@property (nonatomic, strong) SpotifyLyricsPreviewCardView *lyricsPreviewCard;
@property (nonatomic, strong) SpotifyPlaybackTransportView *transportView;
@property (nonatomic, strong, nullable) UIView *toastContainerView;
@property (nonatomic, assign) NSUInteger toastSerial;
@property (nonatomic, copy, nullable) NSString *displayedTrackKey;

@end

@implementation SpotifyNowPlayingView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        [self buildBackground];
        [self buildInterface];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.backgroundGradient.frame = self.bounds;
    [CATransaction commit];
    self.artworkContainer.layer.shadowPath =
        [UIBezierPath bezierPathWithRoundedRect:self.artworkContainer.bounds
                                  cornerRadius:10.0].CGPath;
}

- (void)buildBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.startPoint = CGPointMake(0.1, 0.0);
    self.backgroundGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:self.backgroundGradient];
}

- (void)buildInterface {
    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scrollView.showsVerticalScrollIndicator = YES;
    self.scrollView.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.contentInsetAdjustmentBehavior =
        UIScrollViewContentInsetAdjustmentAlways;
    self.scrollView.accessibilityHint = @"上下滚动可查看更多播放信息";
    [self addSubview:self.scrollView];

    UIView *contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.scrollView addSubview:contentView];

    SpotifyNowPlayingHeaderView *headerView =
        [[SpotifyNowPlayingHeaderView alloc] initWithFrame:CGRectZero];
    [contentView addSubview:headerView];
    [self bindHeaderView:headerView];

    self.artworkContainer = [[UIView alloc] initWithFrame:CGRectZero];
    self.artworkContainer.layer.shadowColor = UIColor.blackColor.CGColor;
    self.artworkContainer.layer.shadowOpacity = 0.36;
    self.artworkContainer.layer.shadowRadius = 22.0;
    self.artworkContainer.layer.shadowOffset = CGSizeMake(0.0, 14.0);
    [contentView addSubview:self.artworkContainer];
    self.artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    self.artworkView.layer.cornerRadius = 10.0;
    [self.artworkContainer addSubview:self.artworkView];

    self.metadataView = [[SpotifyNowPlayingMetadataView alloc] initWithFrame:CGRectZero];
    [contentView addSubview:self.metadataView];
    __weak typeof(self) weakSelf = self;
    self.metadataView.likeBlock = ^{
        if (weakSelf.likeBlock) weakSelf.likeBlock();
    };

    self.lyricsPreviewCard = [[SpotifyLyricsPreviewCardView alloc] initWithFrame:CGRectZero];
    [contentView addSubview:self.lyricsPreviewCard];
    self.lyricsPreviewCard.openLyricsBlock = ^{
        if (weakSelf.lyricsBlock) weakSelf.lyricsBlock();
    };

    self.transportView = [[SpotifyPlaybackTransportView alloc] initWithFrame:CGRectZero];
    [self addSubview:self.transportView];
    [self bindTransportView];

    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self);
        make.bottom.equalTo(self.transportView.mas_top).offset(-8.0);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];
    [headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(4.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.height.mas_equalTo(44.0);
    }];
    [self.artworkContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(headerView.mas_bottom).offset(14.0);
        make.centerX.equalTo(contentView);
        make.width.equalTo(contentView).multipliedBy(0.78);
        make.height.equalTo(self.artworkView.mas_height);
    }];
    [self.artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.bottom.centerX.equalTo(self.artworkContainer);
        make.width.equalTo(self.artworkContainer).priorityLow();
        make.width.lessThanOrEqualTo(@380.0);
        make.height.equalTo(self.artworkView.mas_width);
    }];
    [self.metadataView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.artworkContainer.mas_bottom).offset(16.0);
        make.left.equalTo(contentView).offset(28.0);
        make.right.equalTo(contentView).offset(-24.0);
        make.height.mas_equalTo(62.0);
    }];
    [self.lyricsPreviewCard mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.metadataView.mas_bottom).offset(14.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.height.mas_greaterThanOrEqualTo(156.0);
        make.bottom.equalTo(contentView).offset(-20.0);
    }];
    [self.transportView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(28.0);
        make.right.equalTo(self).offset(-28.0);
        make.bottom.equalTo(self.mas_safeAreaLayoutGuideBottom).offset(-12.0);
        make.height.mas_equalTo(180.0);
    }];
}

- (void)bindHeaderView:(SpotifyNowPlayingHeaderView *)headerView {
    __weak typeof(self) weakSelf = self;
    headerView.closeBlock = ^{
        if (weakSelf.closeBlock) weakSelf.closeBlock();
    };
    headerView.moreBlock = ^{
        if (weakSelf.moreBlock) weakSelf.moreBlock();
    };
}

- (void)bindTransportView {
    __weak typeof(self) weakSelf = self;
    self.transportView.playBlock = ^{
        if (weakSelf.playBlock) weakSelf.playBlock();
    };
    self.transportView.previousBlock = ^{
        if (weakSelf.previousBlock) weakSelf.previousBlock();
    };
    self.transportView.nextBlock = ^{
        if (weakSelf.nextBlock) weakSelf.nextBlock();
    };
    self.transportView.shuffleBlock = ^{
        if (weakSelf.shuffleBlock) weakSelf.shuffleBlock();
    };
    self.transportView.repeatBlock = ^{
        if (weakSelf.repeatBlock) weakSelf.repeatBlock();
    };
    self.transportView.progressBlock = ^(CGFloat progress) {
        if (weakSelf.progressBlock) weakSelf.progressBlock(progress);
    };
    self.transportView.shareBlock = ^{
        if (weakSelf.shareBlock) weakSelf.shareBlock();
    };
    self.transportView.queueBlock = ^{
        if (weakSelf.queueBlock) weakSelf.queueBlock();
    };
}

- (void)updateTrack:(SpotifyTrack *)track animated:(BOOL)animated {
    [self.transportView resetScrubbing];
    NSString *trackKey = track.stableIdentifier;
    if ([trackKey isEqualToString:self.displayedTrackKey ?: @""]) {
        return;
    }
    self.displayedTrackKey = trackKey;
    [self.lyricsPreviewCard updatePaletteIndex:track.paletteIndex];

    void (^updates)(void) = ^{
        [self.artworkView configureWithTrack:track];
        self.artworkView.caption = track.artworkTitle;
        self.artworkView.showsCaption = YES;
        [self.metadataView updateTrack:track];
    };

    NSArray<UIColor *> *oldColors = self.backgroundGradient.colors;
    NSArray<UIColor *> *palette = [SpotifyTheme dimmmedPaletteForIndex:track.paletteIndex];
    NSArray *newColors = @[
        (id)palette[0].CGColor,
        (id)palette[1].CGColor,
        (id)palette[2].CGColor
    ];
    self.backgroundGradient.colors = newColors;
    if (animated && oldColors.count > 0) {
        CABasicAnimation *animation = [CABasicAnimation animationWithKeyPath:@"colors"];
        animation.fromValue = oldColors;
        animation.toValue = newColors;
        animation.duration = 0.35;
        [self.backgroundGradient addAnimation:animation forKey:@"palette"];
    }

    if (animated) {
        [UIView animateWithDuration:0.12 animations:^{
            self.artworkView.alpha = 0.0;
            self.metadataView.alpha = 0.0;
        } completion:^(BOOL finished) {
            updates();
            [UIView animateWithDuration:0.22 animations:^{
                self.artworkView.alpha = 1.0;
                self.metadataView.alpha = 1.0;
            }];
        }];
    } else {
        updates();
    }
}

- (void)updatePlaying:(BOOL)playing {
    [self.transportView updatePlaying:playing];
    CGAffineTransform targetTransform = playing
        ? CGAffineTransformIdentity
        : CGAffineTransformMakeScale(0.94, 0.94);
    float targetShadowOpacity = playing ? 0.40f : 0.22f;
    [UIView animateWithDuration:0.36
                          delay:0.0
         usingSpringWithDamping:0.78
          initialSpringVelocity:0.2
                        options:UIViewAnimationOptionAllowUserInteraction |
                                UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.artworkContainer.transform = targetTransform;
        self.artworkContainer.layer.shadowOpacity = targetShadowOpacity;
    } completion:nil];
}

- (void)updateShuffleEnabled:(BOOL)enabled {
    [self.transportView updateShuffleEnabled:enabled];
}

- (void)updateRepeatMode:(NSInteger)repeatMode {
    [self.transportView updateRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode];
}

- (void)updateLiked:(BOOL)liked {
    [self.metadataView updateLiked:liked];
}

- (void)updateTrialPreview:(BOOL)isTrial duration:(NSTimeInterval)duration {
    [self.metadataView updateTrialPreview:isTrial duration:duration];
}

- (void)updateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration {
    [self.transportView updateProgress:currentTime duration:duration];
}

- (void)showLyricsLoading {
    [self.lyricsPreviewCard showLoading];
}

- (void)updateLyrics:(SpotifyLyrics *)lyrics
     activeLineIndex:(NSInteger)activeLineIndex
            animated:(BOOL)animated {
    [self.lyricsPreviewCard showLyrics:lyrics
                       activeLineIndex:activeLineIndex
                              animated:animated];
}

- (void)showLyricsStatusMessage:(NSString *)message {
    [self.lyricsPreviewCard showStatusMessage:message];
}

- (BOOL)canBeginDismissGesture {
    CGFloat topOffset = -self.scrollView.adjustedContentInset.top;
    return self.scrollView.contentOffset.y <= topOffset + 1.0;
}

- (void)setShareEnabled:(BOOL)enabled {
    [self.transportView setShareEnabled:enabled];
}

- (nullable UIImage *)currentArtworkImage {
    if (CGRectIsEmpty(self.artworkView.bounds)) {
        return nil;
    }
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:self.artworkView.bounds.size];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [self.artworkView drawViewHierarchyInRect:self.artworkView.bounds
                               afterScreenUpdates:YES];
    }];
}

- (void)showMessage:(NSString *)message {
    if (message.length == 0) {
        return;
    }
    [self.toastContainerView removeFromSuperview];
    NSUInteger serial = ++self.toastSerial;

    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.backgroundColor = [SpotifyTheme colorWithHex:0x282828 alpha:0.96];
    container.layer.cornerRadius = 17.0;
    container.layer.borderWidth = 1.0;
    container.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    container.layer.shadowColor = UIColor.blackColor.CGColor;
    container.layer.shadowOpacity = 0.34;
    container.layer.shadowRadius = 12.0;
    container.layer.shadowOffset = CGSizeMake(0.0, 6.0);
    [self addSubview:container];
    self.toastContainerView = container;

    UILabel *toast = [[UILabel alloc] initWithFrame:CGRectZero];
    toast.textColor = [SpotifyTheme primaryText];
    toast.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.numberOfLines = 1;
    toast.text = message;
    [container addSubview:toast];

    [container mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.bottom.equalTo(self.transportView.mas_top).offset(-8.0);
        make.height.mas_equalTo(34.0);
        make.width.mas_lessThanOrEqualTo(self.mas_width).offset(-48.0);
        make.width.mas_greaterThanOrEqualTo(130.0);
    }];
    [toast mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(container).offset(16.0);
        make.right.equalTo(container).offset(-16.0);
        make.top.bottom.equalTo(container);
    }];

    container.alpha = 0.0;
    container.transform = CGAffineTransformMakeTranslation(0.0, 6.0);
    [UIView animateWithDuration:0.18
                          delay:0.0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        container.alpha = 1.0;
        container.transform = CGAffineTransformIdentity;
    } completion:nil];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || serial != self.toastSerial || self.toastContainerView != container) {
            return;
        }
        [UIView animateWithDuration:0.2 animations:^{
            container.alpha = 0.0;
            container.transform = CGAffineTransformMakeTranslation(0.0, 4.0);
        } completion:^(BOOL finished) {
            [container removeFromSuperview];
            if (self.toastContainerView == container) {
                self.toastContainerView = nil;
            }
        }];
    });
}

@end
