//
//  SpotifySearchPromptView.m
//  Spotify
//

#import "SpotifySearchPromptView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchPromptView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation SpotifySearchPromptView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.backgroundColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.10];
    self.layer.cornerRadius = 12.0;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.20].CGColor;

    UIView *iconBackground = [[UIView alloc] initWithFrame:CGRectZero];
    iconBackground.backgroundColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.16];
    iconBackground.layer.cornerRadius = 20.0;
    [self addSubview:iconBackground];

    UIImageView *iconView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"magnifyingglass"
                            size:18.0
                          weight:UIImageSymbolWeightSemibold]];
    iconView.tintColor = [SpotifyTheme brandGreen];
    iconView.contentMode = UIViewContentModeCenter;
    [iconBackground addSubview:iconView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.text = @"歌曲、艺人、专辑、歌单与播客";
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 1;
    [self addSubview:_subtitleLabel];

    UIImageView *arrowView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"arrow.right"
                            size:14.0
                          weight:UIImageSymbolWeightSemibold]];
    arrowView.tintColor = [SpotifyTheme brandGreen];
    arrowView.contentMode = UIViewContentModeCenter;
    [self addSubview:arrowView];

    [iconBackground mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(13.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(40.0);
    }];
    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(iconBackground);
    }];
    [arrowView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-13.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(24.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(iconBackground.mas_right).offset(11.0);
        make.right.lessThanOrEqualTo(arrowView.mas_left).offset(-10.0);
        make.top.equalTo(self).offset(14.0);
        make.height.mas_equalTo(19.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(arrowView.mas_left).offset(-10.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(2.0);
        make.height.mas_equalTo(16.0);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityHint = @"打开独立搜索结果页";
}

- (void)updateWithQuery:(NSString *)query {
    self.titleLabel.text =
        [NSString stringWithFormat:@"查看“%@”的搜索结果", query];
    self.accessibilityLabel = self.titleLabel.text;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.alpha = highlighted ? 0.72 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.985, 0.985)
            : CGAffineTransformIdentity;
    }];
}

@end
