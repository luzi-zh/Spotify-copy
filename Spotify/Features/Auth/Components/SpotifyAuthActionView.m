//
//  SpotifyAuthActionView.m
//  Spotify
//

#import "SpotifyAuthActionView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthActionView ()

@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong, readwrite) UIButton *submitButton;
@property (nonatomic, strong) UIActivityIndicatorView *loadingIndicator;
@property (nonatomic, strong) UIButton *forgotPasswordButton;
@property (nonatomic, strong) UIButton *qrLoginButton;
@property (nonatomic, strong) UIButton *guestButton;
@property (nonatomic, strong) UILabel *termsLabel;
@property (nonatomic, strong) UIButton *footerButton;
@property (nonatomic, assign) BOOL submitting;

@end

@implementation SpotifyAuthActionView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.axis = UILayoutConstraintAxisVertical;
        self.alignment = UIStackViewAlignmentFill;
        self.spacing = 14.0;
        [self buildView];
        [self setRegisterMode:NO loginMethod:SpotifyAuthLoginMethodPassword];
    }
    return self;
}

- (void)buildView {
    _messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _messageLabel.textColor = [SpotifyTheme secondaryText];
    _messageLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightMedium];
    _messageLabel.numberOfLines = 0;
    _messageLabel.hidden = YES;

    _submitButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _submitButton.backgroundColor = [SpotifyTheme brandGreen];
    _submitButton.layer.cornerRadius = 27.0;
    [_submitButton setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _submitButton.titleLabel.font = [SpotifyTheme fontOfSize:16.0 weight:UIFontWeightBold];
    [_submitButton addTarget:self
                      action:@selector(submitTapped:)
            forControlEvents:UIControlEventTouchUpInside];

    _loadingIndicator = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _loadingIndicator.color = UIColor.blackColor;
    _loadingIndicator.hidesWhenStopped = YES;
    [_submitButton addSubview:_loadingIndicator];
    [_loadingIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(_submitButton).offset(-18.0);
        make.centerY.equalTo(_submitButton);
    }];

    _forgotPasswordButton = [self makeTextButtonWithTitle:@"忘记密码？改用验证码登录"
                                                   action:@selector(forgotTapped:)];

    _termsLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _termsLabel.text = @"注册即表示你同意服务条款与隐私政策";
    _termsLabel.textColor = [SpotifyTheme tertiaryText];
    _termsLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    _termsLabel.textAlignment = NSTextAlignmentCenter;
    _termsLabel.numberOfLines = 2;

    UIView *divider = [self makeDivider];
    self.qrLoginButton = [self makeQRLoginButton];
    self.qrLoginButton.hidden = YES;
    self.guestButton = [self makeGuestButton];
    _footerButton = [self makeTextButtonWithTitle:@"还没有账号？立即注册"
                                           action:@selector(footerTapped:)];

    [self addArrangedSubview:_messageLabel];
    [self addArrangedSubview:_submitButton];
    [self addArrangedSubview:_forgotPasswordButton];
    [self addArrangedSubview:_termsLabel];
    [self addArrangedSubview:divider];
    [self addArrangedSubview:self.qrLoginButton];
    [self addArrangedSubview:self.guestButton];
    [self addArrangedSubview:_footerButton];

    [self setCustomSpacing:12.0 afterView:_messageLabel];
    [self setCustomSpacing:12.0 afterView:_submitButton];
    [self setCustomSpacing:18.0 afterView:_forgotPasswordButton];
    [self setCustomSpacing:18.0 afterView:_termsLabel];
    [self setCustomSpacing:20.0 afterView:divider];
    [self setCustomSpacing:10.0 afterView:self.qrLoginButton];
    [self setCustomSpacing:16.0 afterView:self.guestButton];
    [self updateBorderColors];

    [_submitButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(54.0);
    }];
    [_forgotPasswordButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(32.0);
    }];
    [divider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(24.0);
    }];
    [self.qrLoginButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(50.0);
    }];
    [self.guestButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(50.0);
    }];
    [_footerButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(44.0);
    }];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateBorderColors];
    }
}

- (void)updateBorderColors {
    CGColorRef borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
    self.guestButton.layer.borderColor = borderColor;
    self.qrLoginButton.layer.borderColor = borderColor;
}

- (UIButton *)makeGuestButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.backgroundColor = [SpotifyTheme surface];
    button.layer.cornerRadius = 12.0;
    button.layer.borderWidth = 1.0;
    [button setTitle:@"  游客登录 · 无需注册" forState:UIControlStateNormal];
    [button setTitleColor:[SpotifyTheme primaryText] forState:UIControlStateNormal];
    button.titleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightSemibold];
    [button setImage:[SpotifyTheme symbolNamed:@"person.crop.circle"
                                          size:18.0
                                        weight:UIImageSymbolWeightMedium]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme primaryText];
    [button addTarget:self
                action:@selector(guestLoginTapped:)
      forControlEvents:UIControlEventTouchUpInside];
    button.accessibilityHint = @"以游客身份进入，收藏可能不会同步";
    return button;
}

- (UIView *)makeDivider {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    UIView *leftLine = [[UIView alloc] initWithFrame:CGRectZero];
    leftLine.backgroundColor = [SpotifyTheme separator];
    [container addSubview:leftLine];
    UIView *rightLine = [[UIView alloc] initWithFrame:CGRectZero];
    rightLine.backgroundColor = [SpotifyTheme separator];
    [container addSubview:rightLine];

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = @"或";
    label.textColor = [SpotifyTheme tertiaryText];
    label.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightMedium];
    label.textAlignment = NSTextAlignmentCenter;
    [container addSubview:label];

    [label mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(container);
        make.width.mas_equalTo(42.0);
    }];
    [leftLine mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.right.equalTo(label.mas_left).offset(-8.0);
        make.height.mas_equalTo(0.5);
    }];
    [rightLine mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
        make.left.equalTo(label.mas_right).offset(8.0);
        make.height.mas_equalTo(0.5);
    }];
    return container;
}

- (UIButton *)makeQRLoginButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.backgroundColor = [SpotifyTheme elevatedSurface];
    button.layer.cornerRadius = 12.0;
    button.layer.borderWidth = 1.0;
    [button setTitle:@"  使用网易云 App 扫码登录" forState:UIControlStateNormal];
    [button setTitleColor:[SpotifyTheme primaryText] forState:UIControlStateNormal];
    button.titleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightSemibold];
    [button setImage:[SpotifyTheme symbolNamed:@"qrcode"
                                          size:18.0
                                        weight:UIImageSymbolWeightMedium]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme brandGreen];
    [button addTarget:self
                action:@selector(qrLoginTapped:)
      forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (UIButton *)makeTextButtonWithTitle:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:[SpotifyTheme secondaryText] forState:UIControlStateNormal];
    button.titleLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightMedium];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (NSString *)submitTitleForRegisterMode:(BOOL)registerMode
                             loginMethod:(SpotifyAuthLoginMethod)loginMethod
                              submitting:(BOOL)submitting {
    if (submitting) {
        if (registerMode) {
            return @"正在注册…";
        }
        return loginMethod == SpotifyAuthLoginMethodPassword ? @"正在登录…" : @"正在验证…";
    }
    if (registerMode) {
        return @"注册本地账号";
    }
    return loginMethod == SpotifyAuthLoginMethodPassword ? @"密码登录" : @"验证码登录";
}

- (void)setRegisterMode:(BOOL)registerMode {
    [self setRegisterMode:registerMode loginMethod:SpotifyAuthLoginMethodPassword];
}

- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod {
    [self.submitButton setTitle:[self submitTitleForRegisterMode:registerMode
                                                     loginMethod:loginMethod
                                                      submitting:NO]
                       forState:UIControlStateNormal];
    [self.footerButton setTitle:registerMode ? @"已有账号？返回登录" : @"还没有账号？立即注册"
                       forState:UIControlStateNormal];
    self.forgotPasswordButton.hidden =
        registerMode || (loginMethod != SpotifyAuthLoginMethodPassword);
    self.termsLabel.hidden = !registerMode;
    self.qrLoginButton.hidden = YES;
    self.messageLabel.hidden = YES;
}

- (void)showMessage:(NSString *)message isError:(BOOL)isError {
    self.messageLabel.text = message;
    self.messageLabel.textColor = isError
        ? [SpotifyTheme destructiveText]
        : [SpotifyTheme secondaryText];
    self.messageLabel.hidden = NO;
}

- (void)clearMessage {
    self.messageLabel.text = nil;
    self.messageLabel.hidden = YES;
}

- (void)setSubmitting:(BOOL)submitting registerMode:(BOOL)registerMode {
    [self setSubmitting:submitting
           registerMode:registerMode
            loginMethod:SpotifyAuthLoginMethodPassword];
}

- (void)setSubmitting:(BOOL)submitting
         registerMode:(BOOL)registerMode
          loginMethod:(SpotifyAuthLoginMethod)loginMethod {
    self.submitting = submitting;
    self.submitButton.enabled = !submitting;
    self.submitButton.alpha = submitting ? 0.82 : 1.0;
    if (submitting) {
        [self.loadingIndicator startAnimating];
    } else {
        [self.loadingIndicator stopAnimating];
    }
    [self.submitButton setTitle:[self submitTitleForRegisterMode:registerMode
                                                     loginMethod:loginMethod
                                                      submitting:submitting]
                       forState:UIControlStateNormal];
}

- (void)submitTapped:(id)sender {
    if (!self.submitting && self.submitBlock) self.submitBlock();
}

- (void)footerTapped:(id)sender {
    if (self.footerBlock) self.footerBlock();
}

- (void)forgotTapped:(id)sender {
    if (self.forgotPasswordBlock) self.forgotPasswordBlock();
}

- (void)qrLoginTapped:(id)sender {
    if (self.qrLoginBlock) self.qrLoginBlock();
}

- (void)guestLoginTapped:(id)sender {
    if (self.guestLoginBlock) self.guestLoginBlock();
}

@end
