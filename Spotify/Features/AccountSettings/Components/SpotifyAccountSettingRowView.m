//
//  SpotifyAccountSettingRowView.m
//  Spotify
//

#import "SpotifyAccountSettingRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountSettingRowView ()

@property (nonatomic, strong, readwrite) SpotifyAccountSettingItem *item;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UISwitch *toggleView;
@property (nonatomic, strong) UIImageView *chevronView;

@end

@implementation SpotifyAccountSettingRowView

- (instancetype)initWithItem:(SpotifyAccountSettingItem *)item {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _item = item;
        [self buildView];
        [self addTarget:self
                 action:@selector(rowTapped:)
       forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)buildView {
    self.backgroundColor = UIColor.clearColor;

    UIImageView *iconView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:self.item.symbol
                            size:16.0
                          weight:UIImageSymbolWeightMedium]];
    iconView.tintColor = [SpotifyTheme secondaryText];
    iconView.contentMode = UIViewContentModeScaleAspectFit;
    iconView.userInteractionEnabled = NO;
    [self addSubview:iconView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = self.item.title;
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightMedium];
    _titleLabel.numberOfLines = 1;
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    BOOL hasSubtitle = self.item.subtitle.length > 0;
    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.text = self.item.subtitle;
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font =
        [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 1;
    _subtitleLabel.hidden = !hasSubtitle;
    _subtitleLabel.userInteractionEnabled = NO;
    [self addSubview:_subtitleLabel];

    UIView *trailingAnchorView = nil;
    if (self.item.rowType == SpotifyAccountSettingRowTypeToggle) {
        _toggleView = [[UISwitch alloc] initWithFrame:CGRectZero];
        _toggleView.onTintColor = [SpotifyTheme brandGreen];
        _toggleView.on = self.item.isOn;
        _toggleView.transform = CGAffineTransformMakeScale(0.85, 0.85);
        _toggleView.accessibilityLabel = self.item.title;
        [_toggleView addTarget:self
                        action:@selector(toggleChanged:)
              forControlEvents:UIControlEventValueChanged];
        [self addSubview:_toggleView];
        [_toggleView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self).offset(-12.0);
            make.centerY.equalTo(self);
        }];
        trailingAnchorView = _toggleView;
    } else {
        _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _valueLabel.text = self.item.value;
        _valueLabel.textColor = [SpotifyTheme secondaryText];
        _valueLabel.font =
            [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightRegular];
        _valueLabel.textAlignment = NSTextAlignmentRight;
        _valueLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _valueLabel.userInteractionEnabled = NO;
        [self addSubview:_valueLabel];

        _chevronView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:@"chevron.right"
                                size:11.0
                              weight:UIImageSymbolWeightSemibold]];
        _chevronView.tintColor = [SpotifyTheme tertiaryText];
        _chevronView.contentMode = UIViewContentModeCenter;
        _chevronView.userInteractionEnabled = NO;
        [self addSubview:_chevronView];

        [_chevronView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self).offset(-14.0);
            make.centerY.equalTo(self);
            make.width.mas_equalTo(14.0);
            make.height.mas_equalTo(16.0);
        }];
        [_valueLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(_chevronView.mas_left).offset(-6.0);
            make.centerY.equalTo(self);
            make.width.mas_lessThanOrEqualTo(132.0);
            make.height.mas_equalTo(18.0);
        }];
        [_valueLabel setContentHuggingPriority:UILayoutPriorityRequired
                                       forAxis:UILayoutConstraintAxisHorizontal];
        trailingAnchorView = _valueLabel;
    }

    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(14.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(20.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(iconView.mas_right).offset(12.0);
        make.right.lessThanOrEqualTo(trailingAnchorView.mas_left).offset(-8.0);
        if (hasSubtitle) {
            make.top.equalTo(self).offset(10.0);
        } else {
            make.centerY.equalTo(self);
        }
        make.height.mas_equalTo(20.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(trailingAnchorView.mas_left).offset(-8.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(2.0);
        make.height.mas_equalTo(15.0);
    }];

    BOOL isToggle =
        self.item.rowType == SpotifyAccountSettingRowTypeToggle;
    self.isAccessibilityElement = !isToggle;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = self.item.title;
    self.accessibilityValue = self.item.value ?: self.item.subtitle;
    if (isToggle) {
        self.toggleView.accessibilityLabel = self.item.title;
        self.toggleView.accessibilityHint = self.item.subtitle;
    }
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

- (void)toggleChanged:(UISwitch *)sender {
    if (self.toggleBlock) {
        self.toggleBlock(self.item, sender.isOn);
    }
}

- (void)rowTapped:(id)sender {
    if (self.item.rowType == SpotifyAccountSettingRowTypeToggle) {
        BOOL nextValue = !self.toggleView.isOn;
        [self.toggleView setOn:nextValue animated:YES];
        [self toggleChanged:self.toggleView];
        return;
    }
    if (self.selectionBlock) {
        self.selectionBlock(self.item);
    }
}

@end
