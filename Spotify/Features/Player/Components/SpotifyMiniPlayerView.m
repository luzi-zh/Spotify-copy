//
//  SpotifyMiniPlayerView.m
//  Spotify
//

#import "SpotifyMiniPlayerView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyPlayButton.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyMiniPlayerView ()

@property (nonatomic, strong) CAGradientLayer *tintGradientLayer;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *trialBadgeLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UIStackView *subtitleStack;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, strong) SpotifyPlayButton *playButton;
@property (nonatomic, strong) UIButton *openButton;
@property (nonatomic, strong) UIView *progressTrack;
@property (nonatomic, strong) UIView *progressFill;
@property (nonatomic, assign) BOOL liked;
@property (nonatomic, assign) CGFloat playbackProgress;

@end

@implementation SpotifyMiniPlayerView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.backgroundColor = [SpotifyTheme elevatedSurface];
    self.layer.cornerRadius = 10.0;
    self.clipsToBounds = YES;
    self.layer.borderWidth = 1.0;

    _tintGradientLayer = [CAGradientLayer layer];
    _tintGradientLayer.startPoint = CGPointMake(0.0, 0.0);
    _tintGradientLayer.endPoint = CGPointMake(1.0, 1.0);
    [self.layer insertSublayer:_tintGradientLayer atIndex:0];
    [self updateThemeLayers];

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 5.0;
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _trialBadgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _trialBadgeLabel.text = @"试听";
    _trialBadgeLabel.textColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        BOOL light = traits.userInterfaceStyle == UIUserInterfaceStyleLight ||
            (traits.userInterfaceStyle == UIUserInterfaceStyleUnspecified &&
             [SpotifyTheme isLightAppearance]);
        return [SpotifyTheme colorWithHex:light ? 0xB4690E : 0xF5C451 alpha:1.0];
    }];
    _trialBadgeLabel.backgroundColor = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *traits) {
        BOOL light = traits.userInterfaceStyle == UIUserInterfaceStyleLight ||
            (traits.userInterfaceStyle == UIUserInterfaceStyleUnspecified &&
             [SpotifyTheme isLightAppearance]);
        return light
            ? [SpotifyTheme colorWithHex:0xB4690E alpha:0.12]
            : [SpotifyTheme colorWithHex:0xF5C451 alpha:0.16];
    }];
    _trialBadgeLabel.font = [SpotifyTheme fontOfSize:9.5 weight:UIFontWeightBold];
    _trialBadgeLabel.textAlignment = NSTextAlignmentCenter;
    _trialBadgeLabel.layer.cornerRadius = 3.5;
    _trialBadgeLabel.clipsToBounds = YES;
    _trialBadgeLabel.hidden = YES;

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.textColor = [SpotifyTheme secondaryText];
    _artistLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightRegular];
    _artistLabel.numberOfLines = 1;

    _subtitleStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        _trialBadgeLabel, _artistLabel
    ]];
    _subtitleStack.axis = UILayoutConstraintAxisHorizontal;
    _subtitleStack.alignment = UIStackViewAlignmentCenter;
    _subtitleStack.spacing = 5.0;
    _subtitleStack.userInteractionEnabled = NO;
    [self addSubview:_subtitleStack];

    _likeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _likeButton.tintColor = [SpotifyTheme secondaryText];
    [_likeButton addTarget:self
                    action:@selector(likeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_likeButton];

    _playButton = [[SpotifyPlayButton alloc] initWithDiameter:34.0];
    [_playButton addTarget:self
                    action:@selector(playTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_playButton];

    _openButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _openButton.backgroundColor = UIColor.clearColor;
    [_openButton addTarget:self
                    action:@selector(openTouchDown:)
          forControlEvents:UIControlEventTouchDown];
    [_openButton addTarget:self
                    action:@selector(openTouchEnded:)
          forControlEvents:UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    [_openButton addTarget:self
                    action:@selector(openTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    _openButton.accessibilityLabel = @"打开正在播放";
    [self insertSubview:_openButton atIndex:0];

    _progressTrack = [[UIView alloc] initWithFrame:CGRectZero];
    _progressTrack.backgroundColor = [SpotifyTheme separator];
    _progressTrack.layer.cornerRadius = 1.25;
    _progressTrack.clipsToBounds = YES;
    [self addSubview:_progressTrack];
    _progressFill = [[UIView alloc] initWithFrame:CGRectZero];
    _progressFill.backgroundColor = [SpotifyTheme brandGreen];
    [_progressTrack addSubview:_progressFill];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(6.0);
        make.centerY.equalTo(self).offset(-1.0);
        make.width.height.mas_equalTo(48.0);
    }];
    [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-9.0);
        make.centerY.equalTo(self).offset(-1.0);
        make.width.height.mas_equalTo(34.0);
    }];
    [_likeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(_playButton.mas_left).offset(-4.0);
        make.centerY.equalTo(_playButton);
        make.width.height.mas_equalTo(34.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(10.0);
        make.right.lessThanOrEqualTo(_likeButton.mas_left).offset(-6.0);
        make.top.equalTo(self).offset(13.0);
        make.height.mas_equalTo(16.0);
    }];
    [_trialBadgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.mas_equalTo(28.0);
        make.height.mas_equalTo(14.0);
    }];
    [_subtitleStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(_likeButton.mas_left).offset(-6.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(2.0);
        make.height.mas_equalTo(15.0);
    }];
    [_openButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [_progressTrack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(6.0);
        make.right.equalTo(self).offset(-6.0);
        make.bottom.equalTo(self);
        make.height.mas_equalTo(2.5);
    }];

    [self setLiked:NO];
    self.playbackProgress = 0.0;
    [self.playButton setPlaying:NO animated:NO];

    UISwipeGestureRecognizer *openSwipe =
        [[UISwipeGestureRecognizer alloc] initWithTarget:self
                                                  action:@selector(openSwipeRecognized:)];
    openSwipe.direction = UISwipeGestureRecognizerDirectionUp;
    [self addGestureRecognizer:openSwipe];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.tintGradientLayer.frame = self.bounds;
    [CATransaction commit];
    CGFloat fillWidth = CGRectGetWidth(self.progressTrack.bounds) * self.playbackProgress;
    self.progressFill.frame = CGRectMake(0.0,
                                         0.0,
                                         fillWidth,
                                         CGRectGetHeight(self.progressTrack.bounds));
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateThemeLayers];
    }
}

- (void)updateThemeLayers {
    self.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
    if (self.track == nil) {
        self.tintGradientLayer.colors = nil;
        return;
    }
    BOOL isLight = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight ||
        (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleUnspecified &&
         [SpotifyTheme isLightAppearance]);
    NSArray<UIColor *> *palette = [SpotifyTheme paletteForIndex:self.track.paletteIndex];
    CGFloat topAlpha = isLight ? 0.10 : 0.26;
    CGFloat bottomAlpha = isLight ? 0.05 : 0.14;
    self.tintGradientLayer.colors = @[
        (id)[palette[0] colorWithAlphaComponent:topAlpha].CGColor,
        (id)[palette[1] colorWithAlphaComponent:bottomAlpha].CGColor
    ];
}

- (void)configureWithTrack:(SpotifyTrack *)track {
    self.track = track;
    [self.artworkView configureWithTrack:track];
    [self updateThemeLayers];
    self.titleLabel.text = track.title;
    self.artistLabel.text = track.artist;
    self.openButton.accessibilityValue = [NSString stringWithFormat:@"《%@》，%@", track.title, track.artist];
}

- (void)setPlaying:(BOOL)playing {
    [self.playButton setPlaying:playing animated:YES];
}

- (void)setLiked:(BOOL)liked {
    _liked = liked;
    NSString *symbol = liked ? @"heart.fill" : @"heart";
    UIImage *image = [SpotifyTheme symbolNamed:symbol size:17.0 weight:UIImageSymbolWeightSemibold];
    [self.likeButton setImage:image forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? [SpotifyTheme brandGreen] : [SpotifyTheme secondaryText];
    self.likeButton.accessibilityLabel = liked ? @"从喜欢的音乐中移除" : @"添加到喜欢的音乐";
}

- (void)setTrialPreview:(BOOL)isTrial {
    self.trialBadgeLabel.hidden = !isTrial;
}

- (void)setPlaybackProgress:(CGFloat)progress {
    _playbackProgress = MIN(1.0, MAX(0.0, progress));
    [self setNeedsLayout];
}

- (void)openTouchDown:(UIButton *)sender {
    [UIView animateWithDuration:0.12
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState |
                                UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.transform = CGAffineTransformMakeScale(0.985, 0.985);
    } completion:nil];
}

- (void)openTouchEnded:(UIButton *)sender {
    [UIView animateWithDuration:0.18
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState |
                                UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)openTapped:(UIButton *)sender {
    [self openTouchEnded:sender];
    if (self.openPlayerBlock) {
        self.openPlayerBlock();
    }
}

- (void)openSwipeRecognized:(UISwipeGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateEnded &&
        self.openPlayerBlock != nil) {
        self.openPlayerBlock();
    }
}

- (void)playTapped:(id)sender {
    if (self.playToggledBlock) {
        self.playToggledBlock();
    }
}

- (void)likeTapped:(id)sender {
    [self setLiked:!self.liked];
    if (self.liked) {
        self.likeButton.transform = CGAffineTransformMakeScale(1.22, 1.22);
        [UIView animateWithDuration:0.30
                              delay:0.0
             usingSpringWithDamping:0.55
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionBeginFromCurrentState |
                                    UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            self.likeButton.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
    if (self.likeToggledBlock) {
        self.likeToggledBlock();
    }
}

@end
