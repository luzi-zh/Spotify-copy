//
//  SpotifyFeaturedMixView.m
//  Spotify
//

#import "SpotifyFeaturedMixView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyFeaturedMixView ()

@property (nonatomic, strong, readwrite, nullable) SpotifyTrack *track;
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UILabel *eyebrowLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIView *playButton;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;

@end

@implementation SpotifyFeaturedMixView

- (instancetype)initWithTrack:(SpotifyTrack *)track {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildView];
        [self configureWithTrack:track];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.gradientLayer.frame = self.bounds;
    [CATransaction commit];
}

- (void)buildView {
    self.backgroundColor = [SpotifyTheme surface];
    self.clipsToBounds = YES;
    self.layer.cornerRadius = 12.0;
    self.layer.borderWidth = 0.5;

    _gradientLayer = [CAGradientLayer layer];
    _gradientLayer.startPoint = CGPointMake(0.0, 0.0);
    _gradientLayer.endPoint = CGPointMake(1.0, 1.0);
    _gradientLayer.locations = @[@0.0, @0.55, @1.0];
    [self.layer addSublayer:_gradientLayer];

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 8.0;
    _artworkView.showsCaption = NO;
    _artworkView.layer.shadowColor = UIColor.blackColor.CGColor;
    _artworkView.layer.shadowOpacity = 0.24;
    _artworkView.layer.shadowRadius = 10.0;
    _artworkView.layer.shadowOffset = CGSizeMake(0.0, 6.0);
    [self addSubview:_artworkView];

    _eyebrowLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _eyebrowLabel.text = @"编辑精选";
    _eyebrowLabel.textColor = [SpotifyTheme secondaryText];
    _eyebrowLabel.font = [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightSemibold];
    [self addSubview:_eyebrowLabel];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:19.0 weight:UIFontWeightBold];
    _titleLabel.numberOfLines = 2;
    [self addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 1;
    [self addSubview:_subtitleLabel];

    _playButton = [[UIView alloc] initWithFrame:CGRectZero];
    _playButton.backgroundColor = [SpotifyTheme primaryText];
    _playButton.layer.cornerRadius = 16.0;
    _playButton.userInteractionEnabled = NO;
    [self addSubview:_playButton];

    UIImageView *playIcon = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"play.fill" size:13.0 weight:UIImageSymbolWeightBold]];
    playIcon.tintColor = [SpotifyTheme background];
    playIcon.contentMode = UIViewContentModeCenter;
    [_playButton addSubview:playIcon];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(14.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(108.0);
    }];
    [_eyebrowLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(14.0);
        make.top.equalTo(_artworkView).offset(2.0);
        make.right.lessThanOrEqualTo(self).offset(-14.0);
        make.height.mas_equalTo(16.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_eyebrowLabel);
        make.top.equalTo(_eyebrowLabel.mas_bottom).offset(4.0);
        make.right.lessThanOrEqualTo(self).offset(-14.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_eyebrowLabel);
        make.top.equalTo(_titleLabel.mas_bottom).offset(4.0);
        make.right.lessThanOrEqualTo(_playButton.mas_left).offset(-10.0);
        make.bottom.lessThanOrEqualTo(self).offset(-14.0);
    }];
    [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-14.0);
        make.bottom.equalTo(self).offset(-14.0);
        make.width.height.mas_equalTo(32.0);
    }];
    [playIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(_playButton).offset(1.0);
        make.centerY.equalTo(_playButton);
        make.width.height.mas_equalTo(16.0);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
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
    UIColor *surfaceColor =
        [[SpotifyTheme surface] resolvedColorWithTraitCollection:self.traitCollection];
    if (self.track == nil) {
        self.gradientLayer.colors = nil;
        return;
    }
    BOOL isLight = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight ||
        (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleUnspecified &&
         [SpotifyTheme isLightAppearance]);
    NSArray<UIColor *> *palette = [SpotifyTheme paletteForIndex:self.track.paletteIndex];
    CGFloat topAlpha = isLight ? 0.10 : 0.22;
    CGFloat midAlpha = isLight ? 0.04 : 0.08;
    self.gradientLayer.colors = @[
        (id)[palette[0] colorWithAlphaComponent:topAlpha].CGColor,
        (id)[palette[1] colorWithAlphaComponent:midAlpha].CGColor,
        (id)surfaceColor.CGColor
    ];
}

- (void)configureWithTrack:(nullable SpotifyTrack *)track {
    _track = track;
    if (track == nil) {
        self.titleLabel.text = @"";
        self.subtitleLabel.text = @"";
        [self updateThemeLayers];
        return;
    }
    self.eyebrowLabel.text = track.isDemo
        ? [NSString stringWithFormat:@"编辑精选 · %@", SpotifyCopyDemoBadge]
        : @"编辑精选";
    self.titleLabel.text = track.title;
    self.subtitleLabel.text = track.artist;
    [self.artworkView configureWithTrack:track];
    [self updateThemeLayers];

    self.accessibilityLabel =
        [NSString stringWithFormat:@"编辑精选，%@，%@", track.title, track.artist];
    self.accessibilityHint = @"打开推荐合集";
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.14
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.alpha = highlighted ? 0.86 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.985, 0.985)
            : CGAffineTransformIdentity;
    } completion:nil];
}

@end
