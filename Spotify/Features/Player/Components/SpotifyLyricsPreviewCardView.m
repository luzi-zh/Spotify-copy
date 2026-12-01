//
//  SpotifyLyricsPreviewCardView.m
//  Spotify
//

#import "SpotifyLyricsPreviewCardView.h"
#import "SpotifyLyricLine.h"
#import "SpotifyLyrics.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyLyricsPreviewCardView ()

@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *expandBadgeView;
@property (nonatomic, strong) UIStackView *previewStackView;
@property (nonatomic, strong) UILabel *primaryLineLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UILabel *secondLineLabel;
@property (nonatomic, strong) UILabel *thirdLineLabel;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation SpotifyLyricsPreviewCardView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.backgroundGradient.frame = self.bounds;
    [CATransaction commit];
}

- (void)buildView {
    self.backgroundColor = [SpotifyTheme colorWithHex:0x181818 alpha:1.0];
    self.layer.cornerRadius = 16.0;
    self.clipsToBounds = YES;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;

    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.startPoint = CGPointMake(0.0, 0.0);
    self.backgroundGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:self.backgroundGradient];
    [self updatePaletteIndex:0];

    UIView *headerRow = [[UIView alloc] initWithFrame:CGRectZero];
    headerRow.userInteractionEnabled = NO;
    [self addSubview:headerRow];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.titleLabel.text = @"歌词";
    self.titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    self.titleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightBold];
    [headerRow addSubview:self.titleLabel];

    self.expandBadgeView = [self makeExpandBadgeView];
    [headerRow addSubview:self.expandBadgeView];

    self.primaryLineLabel = [self makeLineLabelWithFont:[SpotifyTheme fontOfSize:18.0 weight:UIFontWeightBold]
                                                  color:[UIColor colorWithWhite:1.0 alpha:1.0]
                                          numberOfLines:2];
    self.translationLabel = [self makeLineLabelWithFont:[SpotifyTheme fontOfSize:12.5 weight:UIFontWeightMedium]
                                                  color:[UIColor colorWithWhite:1.0 alpha:0.70]
                                          numberOfLines:1];
    self.secondLineLabel = [self makeLineLabelWithFont:[SpotifyTheme fontOfSize:15.5 weight:UIFontWeightSemibold]
                                                 color:[UIColor colorWithWhite:1.0 alpha:0.58]
                                         numberOfLines:1];
    self.thirdLineLabel = [self makeLineLabelWithFont:[SpotifyTheme fontOfSize:15.5 weight:UIFontWeightSemibold]
                                                color:[UIColor colorWithWhite:1.0 alpha:0.36]
                                        numberOfLines:1];
    self.statusLabel = [self makeLineLabelWithFont:[SpotifyTheme fontOfSize:14.5 weight:UIFontWeightMedium]
                                             color:[UIColor colorWithWhite:1.0 alpha:0.72]
                                     numberOfLines:2];

    self.previewStackView = [[UIStackView alloc] initWithArrangedSubviews:@[
        self.primaryLineLabel,
        self.translationLabel,
        self.secondLineLabel,
        self.thirdLineLabel,
        self.statusLabel
    ]];
    self.previewStackView.axis = UILayoutConstraintAxisVertical;
    self.previewStackView.alignment = UIStackViewAlignmentFill;
    self.previewStackView.spacing = 6.0;
    self.previewStackView.userInteractionEnabled = NO;
    [self addSubview:self.previewStackView];

    [headerRow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self).offset(14.0);
        make.left.equalTo(self).offset(16.0);
        make.right.equalTo(self).offset(-16.0);
        make.height.mas_equalTo(26.0);
    }];
    [self.titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(headerRow);
    }];
    [self.expandBadgeView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(headerRow);
        make.height.mas_equalTo(26.0);
    }];
    [self.previewStackView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(headerRow.mas_bottom).offset(12.0);
        make.left.equalTo(self).offset(16.0);
        make.right.equalTo(self).offset(-16.0);
        make.bottom.lessThanOrEqualTo(self).offset(-16.0);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = @"歌词预览";
    self.accessibilityHint = @"轻点查看全部歌词";

    [self addTarget:self
                action:@selector(cardTapped)
      forControlEvents:UIControlEventTouchUpInside];
    [self showLoading];
}

- (UIView *)makeExpandBadgeView {
    UIView *badge = [[UIView alloc] initWithFrame:CGRectZero];
    badge.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    badge.layer.cornerRadius = 13.0;
    badge.userInteractionEnabled = NO;

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = @"查看全部";
    label.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    label.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightSemibold];

    UIImage *icon = [SpotifyTheme symbolNamed:@"arrow.up.left.and.arrow.down.right"
                                         size:10.5
                                       weight:UIImageSymbolWeightSemibold];
    UIImageView *iconView = [[UIImageView alloc] initWithImage:icon];
    iconView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    iconView.contentMode = UIViewContentModeScaleAspectFit;

    [badge addSubview:label];
    [badge addSubview:iconView];

    [label mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(badge).offset(10.0);
        make.centerY.equalTo(badge);
    }];
    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(label.mas_right).offset(5.0);
        make.right.equalTo(badge).offset(-10.0);
        make.centerY.equalTo(badge);
        make.width.height.mas_equalTo(11.0);
    }];
    return badge;
}

- (UILabel *)makeLineLabelWithFont:(UIFont *)font
                             color:(UIColor *)color
                     numberOfLines:(NSInteger)numberOfLines {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.font = font;
    label.textColor = color;
    label.numberOfLines = numberOfLines;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    return label;
}

- (void)updatePaletteIndex:(NSInteger)paletteIndex {
    NSArray<UIColor *> *palette = [SpotifyTheme paletteForIndex:paletteIndex];
    self.backgroundGradient.colors = @[
        (id)[palette[0] colorWithAlphaComponent:0.42].CGColor,
        (id)[palette[1] colorWithAlphaComponent:0.30].CGColor
    ];
}

- (void)showLoading {
    [self showStatusMessage:@"正在加载歌词…"];
}

- (void)showStatusMessage:(NSString *)message {
    NSString *resolved = message.length > 0 ? message : @"轻点查看全部歌词";
    self.primaryLineLabel.hidden = YES;
    self.translationLabel.hidden = YES;
    self.secondLineLabel.hidden = YES;
    self.thirdLineLabel.hidden = YES;
    self.statusLabel.hidden = NO;
    self.statusLabel.text = resolved;
    self.accessibilityValue = resolved;
}

- (void)showLyrics:(SpotifyLyrics *)lyrics
   activeLineIndex:(NSInteger)activeLineIndex
          animated:(BOOL)animated {
    if (lyrics == nil || lyrics.lines.count == 0) {
        [self showStatusMessage:@"这首歌还没有歌词，轻点查看详情"];
        return;
    }

    NSInteger count = (NSInteger)lyrics.lines.count;
    NSInteger startIndex = 0;
    if (lyrics.hasTimedLyrics && activeLineIndex != NSNotFound &&
        activeLineIndex >= 0 && activeLineIndex < count) {
        startIndex = activeLineIndex;
    }

    SpotifyLyricLine *firstLine = lyrics.lines[(NSUInteger)startIndex];
    SpotifyLyricLine *secondLine =
        (startIndex + 1 < count) ? lyrics.lines[(NSUInteger)(startIndex + 1)] : nil;
    SpotifyLyricLine *thirdLine =
        (startIndex + 2 < count) ? lyrics.lines[(NSUInteger)(startIndex + 2)] : nil;

    void (^applyLines)(void) = ^{
        self.statusLabel.hidden = YES;

        self.primaryLineLabel.hidden = NO;
        self.primaryLineLabel.text = firstLine.text;

        BOOL hasTranslation = firstLine.translation.length > 0;
        self.translationLabel.hidden = !hasTranslation;
        self.translationLabel.text = hasTranslation ? firstLine.translation : nil;

        self.secondLineLabel.hidden = (secondLine == nil);
        self.secondLineLabel.text = secondLine.text;

        self.thirdLineLabel.hidden = (thirdLine == nil);
        self.thirdLineLabel.text = thirdLine.text;
    };

    if (animated) {
        [UIView transitionWithView:self.previewStackView
                          duration:0.18
                           options:UIViewAnimationOptionTransitionCrossDissolve |
                                   UIViewAnimationOptionAllowUserInteraction
                        animations:applyLines
                        completion:nil];
    } else {
        applyLines();
    }

    NSMutableArray<NSString *> *accessibleLines = [NSMutableArray array];
    if (firstLine.text.length > 0) {
        [accessibleLines addObject:firstLine.text];
    }
    if (secondLine.text.length > 0) {
        [accessibleLines addObject:secondLine.text];
    }
    if (thirdLine.text.length > 0) {
        [accessibleLines addObject:thirdLine.text];
    }
    self.accessibilityValue = [accessibleLines componentsJoinedByString:@"，"];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState |
                                UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.985, 0.985)
            : CGAffineTransformIdentity;
        self.alpha = highlighted ? 0.92 : 1.0;
    } completion:nil];
}

- (void)cardTapped {
    if (self.openLyricsBlock) {
        self.openLyricsBlock();
    }
}

@end
