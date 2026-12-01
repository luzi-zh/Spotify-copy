//
//  SpotifyAuthViewController.m
//  Spotify
//

#import "SpotifyAuthViewController.h"
#import "SpotifyAuthService.h"
#import "SpotifyAuthView.h"
#import "SpotifyLocalAccount.h"
#import "SpotifyLocalAccountStore.h"
#import "SpotifyQRLoginViewController.h"
#import "SpotifyTheme.h"

@interface SpotifyAuthViewController () <UITextFieldDelegate>

@property (nonatomic, copy) void (^completionBlock)(SpotifyAuthResult *result);
@property (nonatomic, strong) SpotifyAuthView *authView;
@property (nonatomic, strong) SpotifyAuthService *authService;
@property (nonatomic, strong) SpotifyLocalAccountStore *accountStore;
@property (nonatomic, assign) BOOL submitting;
@property (nonatomic, assign) BOOL sendingCode;
@property (nonatomic, assign) BOOL didHandleDebugFocus;
@property (nonatomic, assign) BOOL didPlayEntranceAnimation;

@end

@implementation SpotifyAuthViewController

- (instancetype)initWithCompletion:(void (^)(SpotifyAuthResult *result))completion {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _completionBlock = [completion copy];
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.authView = [[SpotifyAuthView alloc] initWithFrame:CGRectZero];
    self.view = self.authView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.accountStore = [SpotifyLocalAccountStore sharedStore];
    self.authService = [[SpotifyAuthService alloc] init];
    [self bindForm];

#if DEBUG
    NSString *mode = [NSProcessInfo processInfo].environment[@"SPOTIFY_AUTH_MODE"];
    if ([mode.lowercaseString isEqualToString:@"register"]) {
        [self.authView setMode:SpotifyAuthModeRegister animated:NO];
    }
#endif
    [self reloadRememberedAccountsPrefillingPhone:YES];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (!self.didPlayEntranceAnimation) {
        self.didPlayEntranceAnimation = YES;
        [self.authView playEntranceAnimation];
    }
#if DEBUG
    if (!self.didHandleDebugFocus) {
        self.didHandleDebugFocus = YES;
        NSDictionary<NSString *, NSString *> *environment = [NSProcessInfo processInfo].environment;
        NSString *focus = environment[@"SPOTIFY_AUTH_FOCUS"];
        if ([focus isEqualToString:@"confirm"] &&
            self.authView.mode == SpotifyAuthModeRegister) {
            [self.authView.formView.confirmPasswordField.textField becomeFirstResponder];
        } else if ([focus isEqualToString:@"code"]) {
            [self.authView.formView.codeField.textField becomeFirstResponder];
        } else if ([focus isEqualToString:@"password"]) {
            [self.authView.formView.passwordField.textField becomeFirstResponder];
        }
        if ([environment[@"SPOTIFY_AUTH_AUTOGUEST"] boolValue]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [self continueAsGuest];
            });
        } else if ([environment[@"SPOTIFY_AUTH_AUTOLOGIN"] boolValue]) {
            [self fillDebugCredentials];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [self submit];
            });
        } else if ([environment[@"SPOTIFY_AUTH_AUTOQR"] boolValue]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [self presentQRLogin];
            });
        }
    }
#endif
}

- (void)dealloc {
    [self.authService cancel];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)bindForm {
    SpotifyAuthFormView *form = self.authView.formView;
    form.nicknameField.textField.delegate = self;
    form.accountField.textField.delegate = self;
    form.codeField.textField.delegate = self;
    form.passwordField.textField.delegate = self;
    form.confirmPasswordField.textField.delegate = self;
    [form.accountField.textField addTarget:self
                                    action:@selector(accountFieldEditingChanged:)
                          forControlEvents:UIControlEventEditingChanged];

    __weak typeof(self) weakSelf = self;
    self.authView.modeChangedBlock = ^(SpotifyAuthMode mode) {
        [weakSelf.authView clearMessage];
        [weakSelf reloadRememberedAccountsPrefillingPhone:(mode == SpotifyAuthModeLogin)];
    };
    self.authView.loginMethodChangedBlock = ^(SpotifyAuthLoginMethod method) {
        (void)method;
        [weakSelf.authView clearMessage];
    };
    self.authView.rememberedAccountsView.accountSelectedBlock = ^(SpotifyLocalAccount *account) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.authView.formView.accountField.textField.text = account.phone;
        [self reloadRememberedAccountsPrefillingPhone:NO];
        [self.authView clearMessage];
        if (self.authView.loginMethod == SpotifyAuthLoginMethodPassword) {
            [self.authView.formView.passwordField.textField becomeFirstResponder];
        } else {
            [self.authView.formView.codeField.textField becomeFirstResponder];
        }
    };
    self.authView.submitBlock = ^{
        [weakSelf submit];
    };
    self.authView.forgotPasswordBlock = ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self.authView setLoginMethod:SpotifyAuthLoginMethodCode animated:YES];
        [self.authView showMessage:@"已切换为短信验证码登录，请获取验证码" isError:NO];
        [self.authView.formView.codeField.textField becomeFirstResponder];
    };
    self.authView.qrLoginBlock = ^{
        [weakSelf presentQRLogin];
    };
    form.codeField.sendCodeBlock = ^{
        [weakSelf sendCode];
    };
    self.authView.guestLoginBlock = ^{
        [weakSelf continueAsGuest];
    };
}

- (void)continueAsGuest {
    if (self.submitting) {
        return;
    }
    self.submitting = YES;
    [self.view endEditing:YES];
    UIImpactFeedbackGenerator *feedback =
        [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.28 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        self.submitting = NO;
        [self finishWithResult:[SpotifyAuthResult guestResult]];
    });
}

- (void)finishWithResult:(SpotifyAuthResult *)result {
    [self.authView.formView.codeField stopCountdown];
    if (self.completionBlock) {
        self.completionBlock(result);
    }
}

- (void)submit {
    if (self.submitting) {
        return;
    }

    SpotifyAuthFormView *form = self.authView.formView;
    NSString *nickname =
        [self trimmedText:form.nicknameField.textField.text];
    NSString *phone =
        [self trimmedText:form.accountField.textField.text];
    NSString *captcha =
        [self trimmedText:form.codeField.textField.text];
    NSString *password = form.passwordField.textField.text ?: @"";
    NSString *confirmation = form.confirmPasswordField.textField.text ?: @"";
    BOOL isRegister = self.authView.mode == SpotifyAuthModeRegister;
    BOOL usesPasswordLogin = !isRegister &&
        (self.authView.loginMethod == SpotifyAuthLoginMethodPassword);

    if (![self isValidPhone:phone]) {
        [self.authView showMessage:@"请输入有效的中国大陆手机号码" isError:YES];
        [form.accountField.textField becomeFirstResponder];
        return;
    }
    if (isRegister) {
        if (nickname.length < 2) {
            [self.authView showMessage:@"昵称至少需要 2 个字符" isError:YES];
            [form.nicknameField.textField becomeFirstResponder];
            return;
        }
        if (captcha.length < 4 || captcha.length > 8) {
            [self.authView showMessage:@"请输入收到的短信验证码" isError:YES];
            [form.codeField.textField becomeFirstResponder];
            return;
        }
        if (password.length < 6) {
            [self.authView showMessage:@"密码至少需要 6 个字符" isError:YES];
            [form.passwordField.textField becomeFirstResponder];
            return;
        }
        if (![password isEqualToString:confirmation]) {
            [self.authView showMessage:@"两次输入的密码不一致" isError:YES];
            [form.confirmPasswordField.textField becomeFirstResponder];
            return;
        }
    } else if (usesPasswordLogin) {
        if (password.length == 0) {
            [self.authView showMessage:@"请输入登录密码" isError:YES];
            [form.passwordField.textField becomeFirstResponder];
            return;
        }
    } else {
        if (captcha.length < 4 || captcha.length > 8) {
            [self.authView showMessage:@"请输入收到的短信验证码" isError:YES];
            [form.codeField.textField becomeFirstResponder];
            return;
        }
    }

    [self.view endEditing:YES];
    self.submitting = YES;
    [self.authView clearMessage];
    [self.authView setSubmitting:YES];

    __weak typeof(self) weakSelf = self;
    SpotifyAuthServiceCompletion completion = ^(SpotifyAuthResult *result,
                                                NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.submitting = NO;
        [self.authView setSubmitting:NO];
        if (error || !result) {
            [self.authView showMessage:
                error.localizedDescription ?: @"登录失败，请稍后重试"
                                isError:YES];
            return;
        }
        [self finishWithResult:result];
    };
    if (isRegister) {
        [self.authService registerWithPhone:phone
                                   captcha:captcha
                                  password:password
                                  nickname:nickname
                                completion:completion];
    } else if (usesPasswordLogin) {
        [self.authService loginWithPhone:phone
                                password:password
                              completion:completion];
    } else {
        [self.authService loginWithPhone:phone
                                 captcha:captcha
                              completion:completion];
    }
}

- (void)sendCode {
    if (self.sendingCode) {
        return;
    }
    SpotifyAuthFormView *form = self.authView.formView;
    NSString *phone = [self trimmedText:form.accountField.textField.text];
    if (![self isValidPhone:phone]) {
        [self.authView showMessage:@"请先输入有效的手机号码" isError:YES];
        [form.accountField.textField becomeFirstResponder];
        return;
    }
    if (self.authView.mode == SpotifyAuthModeRegister &&
        [self.accountStore hasAccountForPhone:phone]) {
        [self.authView showMessage:@"该手机号已注册本地账号，请直接切换到登录" isError:YES];
        return;
    }
    if (self.authView.mode == SpotifyAuthModeLogin &&
        ![self.accountStore hasAccountForPhone:phone]) {
        [self.authView showMessage:@"该手机号尚未注册本地账号，请先切换到注册" isError:YES];
        return;
    }

    self.sendingCode = YES;
    [form.codeField setSendingCode:YES];
    [self.authView clearMessage];
    __weak typeof(self) weakSelf = self;
    [self.authService sendCodeForPhone:phone
                            completion:^(BOOL success, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.sendingCode = NO;
        [form.codeField setSendingCode:NO];
        if (!success || error) {
            [self.authView showMessage:
                error.localizedDescription ?: @"验证码发送失败，请稍后重试"
                                isError:YES];
            return;
        }
        [form.codeField startCountdownFromSeconds:60];
        [self.authView showMessage:@"验证码已发送，请查看手机短信" isError:NO];
        [form.codeField.textField becomeFirstResponder];
    }];
}

- (void)presentQRLogin {
    if (self.presentedViewController || self.submitting) {
        return;
    }
    __weak typeof(self) weakSelf = self;
    SpotifyQRLoginViewController *qrController =
        [[SpotifyQRLoginViewController alloc]
            initWithCompletion:^(SpotifyAuthResult *result) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self dismissViewControllerAnimated:YES completion:^{
            if (result) {
                [self finishWithResult:result];
            }
        }];
    }];
    [self presentViewController:qrController animated:YES completion:nil];
}

- (void)reloadRememberedAccountsPrefillingPhone:(BOOL)prefillPhone {
    SpotifyAuthFormView *form = self.authView.formView;
    NSArray<SpotifyLocalAccount *> *accounts = self.accountStore.accounts;
    NSString *lastPhone = self.accountStore.lastUsedPhone;
    NSString *currentPhone = [self trimmedText:form.accountField.textField.text];
    if (prefillPhone &&
        self.authView.mode == SpotifyAuthModeLogin &&
        lastPhone.length > 0 &&
        currentPhone.length == 0) {
        form.accountField.textField.text = lastPhone;
        currentPhone = lastPhone;
    }
    [self.authView.rememberedAccountsView configureWithAccounts:accounts
                                                  selectedPhone:currentPhone];
    [self.authView refreshRememberedAccountsVisibility];
}

- (void)accountFieldEditingChanged:(UITextField *)textField {
    [self reloadRememberedAccountsPrefillingPhone:NO];
}

- (BOOL)isValidPhone:(NSString *)phone {
    NSString *pattern = @"^1[3-9][0-9]{9}$";
    NSPredicate *predicate =
        [NSPredicate predicateWithFormat:@"SELF MATCHES %@", pattern];
    return [predicate evaluateWithObject:phone ?: @""];
}

- (NSString *)trimmedText:(NSString *)text {
    return [(text ?: @"") stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)fillDebugCredentials {
    SpotifyAuthFormView *form = self.authView.formView;
    form.accountField.textField.text = @"13800000000";
    form.codeField.textField.text = @"1234";
    form.passwordField.textField.text = @"debug123";
    if (self.authView.mode == SpotifyAuthModeRegister) {
        form.nicknameField.textField.text = @"调试用户";
        form.confirmPasswordField.textField.text = @"debug123";
    }
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    SpotifyAuthFormView *form = self.authView.formView;
    BOOL isRegister = self.authView.mode == SpotifyAuthModeRegister;
    if (textField == form.nicknameField.textField) {
        [form.accountField.textField becomeFirstResponder];
    } else if (textField == form.accountField.textField) {
        if (!isRegister && self.authView.loginMethod == SpotifyAuthLoginMethodPassword) {
            [form.passwordField.textField becomeFirstResponder];
        } else {
            [form.codeField.textField becomeFirstResponder];
        }
    } else if (textField == form.codeField.textField && isRegister) {
        [form.passwordField.textField becomeFirstResponder];
    } else if (textField == form.passwordField.textField && isRegister) {
        [form.confirmPasswordField.textField becomeFirstResponder];
    } else {
        [self submit];
    }
    return YES;
}

@end
