//
//  SpotifyProfileMenuRowView.m
//  Spotify
//

#import "SpotifyProfileMenuRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyProfileMenuRowView ()

@property (nonatomic, copy, readwrite) NSString *itemTitle;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UIImageView *chevronView;
@property (nonatomic, assign, getter=isDestructive) BOOL destructive;

@end

@implementation SpotifyProfileMenuRowView

- (instancetype)initWithItem:(SpotifyProfileMenuItem *)item {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.destructive = item.isDestructive;
        self.itemTitle = item.title;
        self.backgroundColor = UIColor.clearColor;

        _iconView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:item.symbol
                                size:16.0
                              weight:UIImageSymbolWeightMedium]];
        _iconView.tintColor =
            item.isDestructive ? [SpotifyTheme destructiveText]
                               : [SpotifyTheme secondaryText];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.userInteractionEnabled = NO;
        [self addSubview:_iconView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = item.title;
        _titleLabel.textColor =
            item.isDestructive ? [SpotifyTheme destructiveText]
                               : [SpotifyTheme primaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightMedium];
        _titleLabel.numberOfLines = 1;
        _titleLabel.userInteractionEnabled = NO;
        [self addSubview:_titleLabel];

        BOOL hasSubtitle = item.subtitle.length > 0;
        _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitleLabel.text = item.subtitle;
        _subtitleLabel.textColor = [SpotifyTheme secondaryText];
        _subtitleLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
        _subtitleLabel.numberOfLines = 1;
        _subtitleLabel.hidden = !hasSubtitle;
        _subtitleLabel.userInteractionEnabled = NO;
        [self addSubview:_subtitleLabel];

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.text = item.badge;
        _badgeLabel.textColor = [SpotifyTheme secondaryText];
        _badgeLabel.backgroundColor = UIColor.clearColor;
        _badgeLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightRegular];
        _badgeLabel.textAlignment = NSTextAlignmentRight;
        _badgeLabel.hidden = item.badge.length == 0;
        _badgeLabel.userInteractionEnabled = NO;
        [self addSubview:_badgeLabel];

        _chevronView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:@"chevron.right"
                                size:11.0
                              weight:UIImageSymbolWeightSemibold]];
        _chevronView.tintColor = [SpotifyTheme tertiaryText];
        _chevronView.contentMode = UIViewContentModeCenter;
        _chevronView.hidden = item.isDestructive;
        _chevronView.userInteractionEnabled = NO;
        [self addSubview:_chevronView];

        [_iconView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self).offset(14.0);
            make.centerY.equalTo(self);
            make.width.height.mas_equalTo(20.0);
        }];
        [_chevronView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self).offset(-14.0);
            make.centerY.equalTo(self);
            make.width.mas_equalTo(item.isDestructive ? 0.0 : 14.0);
            make.height.mas_equalTo(16.0);
        }];
        [_badgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(_chevronView.mas_left).offset(item.isDestructive ? 0.0 : -6.0);
            make.centerY.equalTo(self);
        }];
        [_badgeLabel setContentHuggingPriority:UILayoutPriorityRequired
                                       forAxis:UILayoutConstraintAxisHorizontal];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_iconView.mas_right).offset(12.0);
            make.right.lessThanOrEqualTo(_badgeLabel.mas_left).offset(-8.0);
            if (hasSubtitle) {
                make.top.equalTo(self).offset(8.0);
            } else {
                make.centerY.equalTo(self);
            }
            make.height.mas_equalTo(20.0);
        }];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_titleLabel);
            make.right.lessThanOrEqualTo(_badgeLabel.mas_left).offset(-8.0);
            make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
            make.height.mas_equalTo(15.0);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        self.accessibilityLabel = item.title;
        self.accessibilityValue = item.badge.length > 0 ? item.badge : item.subtitle;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.backgroundColor = highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
    } completion:nil];
}

@end
