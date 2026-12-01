//
//  SpotifyQuickActionView.m
//  Spotify
//

#import "SpotifyQuickActionView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyQuickActionView ()

@property (nonatomic, strong) UIColor *accentColor;

@end

@implementation SpotifyQuickActionView

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                  accentColor:(UIColor *)accentColor {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        (void)subtitle;
        _accentColor = accentColor;
        self.backgroundColor = [SpotifyTheme elevatedSurface];
        self.layer.cornerRadius = 10.0;

        UIImageView *iconView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:symbolName
                                 size:14.0
                               weight:UIImageSymbolWeightSemibold]];
        iconView.tintColor = [SpotifyTheme primaryText];
        iconView.contentMode = UIViewContentModeScaleAspectFit;

        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        titleLabel.text = title;
        titleLabel.textColor = [SpotifyTheme primaryText];
        titleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightSemibold];
        titleLabel.adjustsFontSizeToFitWidth = YES;
        titleLabel.minimumScaleFactor = 0.80;

        UIStackView *contentStack = [[UIStackView alloc] initWithArrangedSubviews:@[
            iconView, titleLabel
        ]];
        contentStack.axis = UILayoutConstraintAxisHorizontal;
        contentStack.alignment = UIStackViewAlignmentCenter;
        contentStack.spacing = 6.0;
        contentStack.userInteractionEnabled = NO;
        [self addSubview:contentStack];

        [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.width.height.mas_equalTo(16.0);
        }];
        [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
            make.center.equalTo(self);
            make.left.greaterThanOrEqualTo(self).offset(8.0);
            make.right.lessThanOrEqualTo(self).offset(-8.0);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityLabel = title;
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState |
                                UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.alpha = highlighted ? 0.72 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.97, 0.97)
            : CGAffineTransformIdentity;
    } completion:nil];
}

@end
