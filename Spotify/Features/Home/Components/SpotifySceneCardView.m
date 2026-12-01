//
//  SpotifySceneCardView.m
//  Spotify
//

#import "SpotifySceneCardView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySceneCardView ()

@property (nonatomic, strong, readwrite, nullable) SpotifyTrack *track;
@property (nonatomic, strong, readwrite, nullable) SpotifyHomeCategory *category;
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UILabel *demoBadgeLabel;

@end

@implementation SpotifySceneCardView

- (instancetype)initWithCategory:(SpotifyHomeCategory *)category {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _category = category;
        _track = category.collection;
        self.clipsToBounds = YES;
        self.layer.cornerRadius = 10.0;

        [self buildViewWithTitle:category.title
                        subtitle:category.subtitle
                      symbolName:category.symbolName
                          isDemo:category.collection.isDemo];
        [self applyPaletteForIndex:category.paletteIndex];

        self.isAccessibilityElement = YES;
        self.accessibilityLabel =
            [NSString stringWithFormat:@"%@场景，%@", category.title, category.subtitle];
        self.accessibilityHint = @"打开分类搜索";
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (instancetype)initWithTrack:(SpotifyTrack *)track
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName {
    SpotifyHomeCategory *category =
        [[SpotifyHomeCategory alloc] initWithTitle:track.title
                                          subtitle:subtitle
                                        symbolName:symbolName
                                     searchKeyword:track.title
                                      paletteIndex:track.paletteIndex
                                        collection:track];
    return [self initWithCategory:category];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.gradientLayer.frame = self.bounds;
    [CATransaction commit];
}

- (void)buildViewWithTitle:(NSString *)title
                  subtitle:(NSString *)subtitle
                symbolName:(NSString *)symbolName
                    isDemo:(BOOL)isDemo {
    _gradientLayer = [CAGradientLayer layer];
    _gradientLayer.startPoint = CGPointMake(0.0, 0.0);
    _gradientLayer.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:_gradientLayer];

    UIImageView *watermarkView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:symbolName
                             size:32.0
                           weight:UIImageSymbolWeightMedium]];
    watermarkView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    watermarkView.contentMode = UIViewContentModeScaleAspectFit;
    watermarkView.userInteractionEnabled = NO;
    [self addSubview:watermarkView];

    _demoBadgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _demoBadgeLabel.text = SpotifyCopyDemoBadge;
    _demoBadgeLabel.textColor = [SpotifyTheme colorWithHex:0x121212 alpha:1.0];
    _demoBadgeLabel.backgroundColor = [SpotifyTheme colorWithHex:0xF4C542 alpha:0.95];
    _demoBadgeLabel.font = [SpotifyTheme fontOfSize:9.5 weight:UIFontWeightBold];
    _demoBadgeLabel.textAlignment = NSTextAlignmentCenter;
    _demoBadgeLabel.layer.cornerRadius = 6.0;
    _demoBadgeLabel.clipsToBounds = YES;
    _demoBadgeLabel.hidden = !isDemo;
    [self addSubview:_demoBadgeLabel];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = title;
    titleLabel.textColor = UIColor.whiteColor;
    titleLabel.font = [SpotifyTheme fontOfSize:16.0 weight:UIFontWeightBold];
    titleLabel.numberOfLines = 1;
    titleLabel.adjustsFontSizeToFitWidth = YES;
    titleLabel.minimumScaleFactor = 0.84;
    [self addSubview:titleLabel];

    UILabel *subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    subtitleLabel.text = subtitle;
    subtitleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];
    subtitleLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    subtitleLabel.numberOfLines = 2;
    [self addSubview:subtitleLabel];

    [watermarkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-10.0);
        make.bottom.equalTo(self).offset(-8.0);
        make.width.height.mas_equalTo(36.0);
    }];
    [_demoBadgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-10.0);
        make.top.equalTo(self).offset(12.0);
        make.width.mas_equalTo(34.0);
        make.height.mas_equalTo(18.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(14.0);
        make.top.equalTo(self).offset(13.0);
        make.right.lessThanOrEqualTo(self).offset(-12.0);
        make.height.mas_equalTo(21.0);
    }];
    [subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(14.0);
        make.right.equalTo(watermarkView.mas_left).offset(-6.0);
        make.top.equalTo(titleLabel.mas_bottom).offset(4.0);
    }];
}

- (void)applyPaletteForIndex:(NSInteger)paletteIndex {
    NSArray<UIColor *> *palette = [SpotifyTheme paletteForIndex:paletteIndex];
    self.gradientLayer.colors = @[
        (id)[palette[0] colorWithAlphaComponent:0.88].CGColor,
        (id)[palette[2] colorWithAlphaComponent:0.96].CGColor
    ];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.13
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.alpha = highlighted ? 0.78 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.97, 0.97)
            : CGAffineTransformIdentity;
    } completion:nil];
}

@end
