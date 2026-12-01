//
//  SpotifyPlayButton.m
//  Spotify
//

#import "SpotifyPlayButton.h"
#import "SpotifyTheme.h"

@interface SpotifyPlayButton ()

@property (nonatomic, assign) CGFloat diameter;
@property (nonatomic, strong) UIImageView *iconView;

@end

@implementation SpotifyPlayButton

- (instancetype)initWithDiameter:(CGFloat)diameter {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _diameter = diameter;
        self.backgroundColor = [SpotifyTheme brandGreen];
        self.layer.shadowColor = UIColor.blackColor.CGColor;
        self.layer.shadowOpacity = 0.22;
        self.layer.shadowRadius = 8.0;
        self.layer.shadowOffset = CGSizeMake(0.0, 4.0);

        _iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.tintColor = [UIColor colorWithRed:0.025 green:0.025 blue:0.025 alpha:1.0];
        _iconView.userInteractionEnabled = NO;
        [self addSubview:_iconView];

        self.isAccessibilityElement = YES;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        _playing = NO;
        [self updateIconAnimated:NO];
    }
    return self;
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(self.diameter, self.diameter);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.layer.cornerRadius = CGRectGetWidth(self.bounds) / 2.0;
    CGFloat iconSide = self.diameter * 0.42;
    self.iconView.frame = CGRectMake((CGRectGetWidth(self.bounds) - iconSide) / 2.0,
                                     (CGRectGetHeight(self.bounds) - iconSide) / 2.0,
                                     iconSide,
                                     iconSide);
}

- (void)setPlaying:(BOOL)playing {
    [self setPlaying:playing animated:NO];
}

- (void)setPlaying:(BOOL)playing animated:(BOOL)animated {
    _playing = playing;
    [self updateIconAnimated:animated];
}

- (void)updateIconAnimated:(BOOL)animated {
    NSString *symbol = self.isPlaying ? @"pause.fill" : @"play.fill";
    UIImage *image = [SpotifyTheme symbolNamed:symbol
                                          size:self.diameter * 0.4
                                        weight:UIImageSymbolWeightBold];
    self.iconView.image = image;
    self.accessibilityLabel = self.isPlaying ? @"暂停" : @"播放";
    self.accessibilityValue = self.isPlaying ? @"正在播放" : @"已暂停";

    if (animated) {
        [UIView transitionWithView:self.iconView
                          duration:0.16
                           options:UIViewAnimationOptionTransitionCrossDissolve
                        animations:^{
            self.iconView.image = image;
        } completion:nil];
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    CGFloat scale = highlighted ? 0.93 : 1.0;
    [UIView animateWithDuration:0.12
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.transform = CGAffineTransformMakeScale(scale, scale);
        self.backgroundColor = highlighted ? [SpotifyTheme brandGreenPressed] : [SpotifyTheme brandGreen];
    } completion:nil];
}

@end
