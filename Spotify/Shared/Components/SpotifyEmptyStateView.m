//
//  SpotifyEmptyStateView.m
//  Spotify
//

#import "SpotifyEmptyStateView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyEmptyStateView ()

@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UIButton *actionButton;

@end

@implementation SpotifyEmptyStateView

- (instancetype)initWithSymbolName:(nullable NSString *)symbolName
                             title:(NSString *)title
                           message:(nullable NSString *)message
                       actionTitle:(nullable NSString *)actionTitle {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildInterface];
        [self configureWithSymbolName:symbolName
                                title:title
                              message:message
                          actionTitle:actionTitle];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme surface];
    self.layer.cornerRadius = 14.0;
    self.layer.borderWidth = 0.5;
    [self updateBorderColor];

    _contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _contentStack.axis = UILayoutConstraintAxisVertical;
    _contentStack.alignment = UIStackViewAlignmentCenter;
    _contentStack.spacing = 6.0;
    [self addSubview:_contentStack];

    _iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _iconView.contentMode = UIViewContentModeScaleAspectFit;
    _iconView.tintColor = [SpotifyTheme secondaryText];
    [_contentStack addArrangedSubview:_iconView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightSemibold];
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.numberOfLines = 2;
    [_contentStack addArrangedSubview:_titleLabel];

    _messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _messageLabel.textColor = [SpotifyTheme secondaryText];
    _messageLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightRegular];
    _messageLabel.textAlignment = NSTextAlignmentCenter;
    _messageLabel.numberOfLines = 3;
    [_contentStack addArrangedSubview:_messageLabel];

    _actionButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _actionButton.backgroundColor = [SpotifyTheme brandGreen];
    [_actionButton setTitleColor:[SpotifyTheme background] forState:UIControlStateNormal];
    _actionButton.titleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightBold];
    _actionButton.layer.cornerRadius = 16.0;
    _actionButton.contentEdgeInsets = UIEdgeInsetsMake(6.0, 18.0, 6.0, 18.0);
    [_actionButton addTarget:self
                      action:@selector(actionButtonTapped:)
            forControlEvents:UIControlEventTouchUpInside];
    [_contentStack addArrangedSubview:_actionButton];

    [_contentStack setCustomSpacing:10.0 afterView:_messageLabel];

    [_contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerY.equalTo(self);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.top.greaterThanOrEqualTo(self).offset(16.0);
        make.bottom.lessThanOrEqualTo(self).offset(-16.0);
    }];
    [_iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(24.0);
    }];
    [_actionButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(32.0);
    }];
}

- (void)configureWithSymbolName:(nullable NSString *)symbolName
                          title:(NSString *)title
                        message:(nullable NSString *)message
                    actionTitle:(nullable NSString *)actionTitle {
    if (symbolName.length > 0) {
        self.iconView.image = [SpotifyTheme symbolNamed:symbolName
                                                   size:20.0
                                                 weight:UIImageSymbolWeightMedium];
        self.iconView.hidden = NO;
    } else {
        self.iconView.image = nil;
        self.iconView.hidden = YES;
    }
    self.titleLabel.text = title;
    self.messageLabel.text = message;
    self.messageLabel.hidden = message.length == 0;

    if (actionTitle.length > 0) {
        [self.actionButton setTitle:actionTitle forState:UIControlStateNormal];
        self.actionButton.accessibilityLabel = actionTitle;
        self.actionButton.hidden = NO;
    } else {
        self.actionButton.hidden = YES;
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateBorderColor];
    }
}

- (void)updateBorderColor {
    self.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
}

- (void)actionButtonTapped:(id)sender {
    if (self.actionBlock) {
        self.actionBlock();
    }
}

@end
