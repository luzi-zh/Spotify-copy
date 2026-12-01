//
//  SpotifyAuthFormView.m
//  Spotify
//

#import "SpotifyAuthFormView.h"
#import "SpotifyAuthCodeFieldView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthFormView ()

@property (nonatomic, assign, readwrite) SpotifyAuthLoginMethod loginMethod;
@property (nonatomic, assign) BOOL registerMode;
@property (nonatomic, strong) UIView *loginMethodContainer;
@property (nonatomic, strong) UIButton *passwordMethodButton;
@property (nonatomic, strong) UIButton *codeMethodButton;
@property (nonatomic, strong, readwrite) SpotifyAuthFieldView *nicknameField;
@property (nonatomic, strong, readwrite) SpotifyAuthFieldView *accountField;
@property (nonatomic, strong, readwrite) SpotifyAuthCodeFieldView *codeField;
@property (nonatomic, strong, readwrite) SpotifyAuthFieldView *passwordField;
@property (nonatomic, strong, readwrite) SpotifyAuthFieldView *confirmPasswordField;

@end

@implementation SpotifyAuthFormView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.axis = UILayoutConstraintAxisVertical;
        self.spacing = 16.0;
        _loginMethod = SpotifyAuthLoginMethodPassword;

        _loginMethodContainer = [self buildLoginMethodContainer];

        _nicknameField = [[SpotifyAuthFieldView alloc] initWithPlaceholder:@"你的昵称"
                                                                    symbol:@"person"
                                                                  secure:NO];
        _nicknameField.textField.textContentType = UITextContentTypeNickname;
        _nicknameField.textField.returnKeyType = UIReturnKeyNext;

        _accountField = [[SpotifyAuthFieldView alloc] initWithPlaceholder:@"手机号码"
                                                                   symbol:@"iphone"
                                                                 secure:NO];
        _accountField.textField.textContentType = UITextContentTypeTelephoneNumber;
        _accountField.textField.keyboardType = UIKeyboardTypePhonePad;
        _accountField.textField.returnKeyType = UIReturnKeyNext;

        _codeField = [[SpotifyAuthCodeFieldView alloc] initWithFrame:CGRectZero];

        _passwordField = [[SpotifyAuthFieldView alloc] initWithPlaceholder:@"密码"
                                                                    symbol:@"lock"
                                                                  secure:YES];
        _passwordField.textField.textContentType = UITextContentTypePassword;
        _passwordField.textField.returnKeyType = UIReturnKeyDone;

        _confirmPasswordField = [[SpotifyAuthFieldView alloc] initWithPlaceholder:@"再次输入密码"
                                                                           symbol:@"lock"
                                                                         secure:YES];
        _confirmPasswordField.textField.textContentType = UITextContentTypeNewPassword;
        _confirmPasswordField.textField.returnKeyType = UIReturnKeyDone;

        [self addArrangedSubview:_loginMethodContainer];
        [self addArrangedSubview:_nicknameField];
        [self addArrangedSubview:_accountField];
        [self addArrangedSubview:_codeField];
        [self addArrangedSubview:_passwordField];
        [self addArrangedSubview:_confirmPasswordField];

        [_loginMethodContainer mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(38.0);
        }];
        for (UIView *field in @[_nicknameField, _accountField, _codeField, _passwordField, _confirmPasswordField]) {
            [field mas_makeConstraints:^(MASConstraintMaker *make) {
                make.height.mas_equalTo(54.0);
            }];
        }

        [self setRegisterMode:NO loginMethod:SpotifyAuthLoginMethodPassword];
    }
    return self;
}

- (UIView *)buildLoginMethodContainer {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.backgroundColor = [SpotifyTheme subtleSurface];
    container.layer.cornerRadius = 10.0;

    _passwordMethodButton = [self makeMethodButtonWithTitle:@"密码登录"
                                                     method:SpotifyAuthLoginMethodPassword];
    _codeMethodButton = [self makeMethodButtonWithTitle:@"验证码登录"
                                                 method:SpotifyAuthLoginMethodCode];
    [container addSubview:_passwordMethodButton];
    [container addSubview:_codeMethodButton];

    [_passwordMethodButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.bottom.equalTo(container).insets(UIEdgeInsetsMake(3.0, 3.0, 3.0, 0.0));
        make.width.equalTo(_codeMethodButton);
    }];
    [_codeMethodButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.top.bottom.equalTo(container).insets(UIEdgeInsetsMake(3.0, 0.0, 3.0, 3.0));
        make.left.equalTo(_passwordMethodButton.mas_right).offset(3.0);
    }];
    return container;
}

- (UIButton *)makeMethodButtonWithTitle:(NSString *)title
                                 method:(SpotifyAuthLoginMethod)method {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    button.titleLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightSemibold];
    button.layer.cornerRadius = 8.0;
    button.tag = method;
    [button addTarget:self
               action:@selector(loginMethodTapped:)
     forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)loginMethodTapped:(UIButton *)sender {
    SpotifyAuthLoginMethod method = (SpotifyAuthLoginMethod)sender.tag;
    if (method == self.loginMethod) {
        return;
    }
    [self setRegisterMode:self.registerMode loginMethod:method];
    if (self.loginMethodChangedBlock) {
        self.loginMethodChangedBlock(method);
    }
}

- (void)setRegisterMode:(BOOL)registerMode {
    [self setRegisterMode:registerMode loginMethod:self.loginMethod];
}

- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod {
    _registerMode = registerMode;
    _loginMethod = loginMethod;

    self.loginMethodContainer.hidden = registerMode;
    [self updateLoginMethodButtons];

    if (registerMode) {
        self.nicknameField.hidden = NO;
        self.accountField.hidden = NO;
        self.codeField.hidden = NO;
        self.passwordField.hidden = NO;
        self.confirmPasswordField.hidden = NO;
        self.codeField.textField.returnKeyType = UIReturnKeyNext;
        self.passwordField.textField.returnKeyType = UIReturnKeyNext;
        self.passwordField.textField.textContentType = UITextContentTypeNewPassword;
    } else if (loginMethod == SpotifyAuthLoginMethodPassword) {
        self.nicknameField.hidden = YES;
        self.accountField.hidden = NO;
        self.codeField.hidden = YES;
        self.passwordField.hidden = NO;
        self.confirmPasswordField.hidden = YES;
        self.passwordField.textField.returnKeyType = UIReturnKeyDone;
        self.passwordField.textField.textContentType = UITextContentTypePassword;
    } else {
        self.nicknameField.hidden = YES;
        self.accountField.hidden = NO;
        self.codeField.hidden = NO;
        self.passwordField.hidden = YES;
        self.confirmPasswordField.hidden = YES;
        self.codeField.textField.returnKeyType = UIReturnKeyDone;
    }
}

- (void)updateLoginMethodButtons {
    BOOL passwordSelected = self.loginMethod == SpotifyAuthLoginMethodPassword;
    self.passwordMethodButton.backgroundColor =
        passwordSelected ? [SpotifyTheme elevatedSurface] : UIColor.clearColor;
    self.codeMethodButton.backgroundColor =
        passwordSelected ? UIColor.clearColor : [SpotifyTheme elevatedSurface];
    [self.passwordMethodButton setTitleColor:passwordSelected ? [SpotifyTheme primaryText] : [SpotifyTheme secondaryText]
                                    forState:UIControlStateNormal];
    [self.codeMethodButton setTitleColor:passwordSelected ? [SpotifyTheme secondaryText] : [SpotifyTheme primaryText]
                                forState:UIControlStateNormal];
}

@end
