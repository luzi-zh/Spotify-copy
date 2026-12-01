//
//  SpotifyFilterPill.m
//  Spotify
//

#import "SpotifyFilterPill.h"
#import "SpotifyTheme.h"

@interface SpotifyFilterPill ()

@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation SpotifyFilterPill

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _title = [title copy];
        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = title;
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightSemibold];
        _titleLabel.userInteractionEnabled = NO;
        [self addSubview:_titleLabel];

        self.layer.cornerRadius = 17.0;
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = title;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        [self updateAppearance];
    }
    return self;
}

- (CGSize)intrinsicContentSize {
    CGSize labelSize = self.titleLabel.intrinsicContentSize;
    return CGSizeMake(labelSize.width + 28.0, 34.0);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.titleLabel.frame = CGRectInset(self.bounds, 14.0, 6.0);
}

- (void)setSelected:(BOOL)selected {
    [super setSelected:selected];
    self.accessibilityTraits = selected
        ? (UIAccessibilityTraitButton | UIAccessibilityTraitSelected)
        : UIAccessibilityTraitButton;
    [self updateAppearance];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.1 animations:^{
        self.alpha = highlighted ? 0.72 : 1.0;
    }];
}

- (void)updateAppearance {
    self.backgroundColor = self.isSelected ? [SpotifyTheme primaryText] : [SpotifyTheme subtleSurface];
    self.titleLabel.textColor = self.isSelected ? [SpotifyTheme background] : [SpotifyTheme primaryText];
}

@end
