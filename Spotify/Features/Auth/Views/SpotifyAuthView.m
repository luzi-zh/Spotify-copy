//
//  SpotifyAuthView.m
//  Spotify
//

#import "SpotifyAuthView.h"
#import "SpotifyAuthActionView.h"
#import "SpotifyAuthHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthView () <UIGestureRecognizerDelegate>

@property (nonatomic, assign, readwrite) SpotifyAuthMode mode;
@property (nonatomic, assign, readwrite) SpotifyAuthLoginMethod loginMethod;
@property (nonatomic, strong, readwrite) UIScrollView *scrollView;
@property (nonatomic, strong) SpotifyAuthHeaderView *headerView;
@property (nonatomic, strong) SpotifyAuthModeSelector *modeSelector;
@property (nonatomic, strong, readwrite) SpotifyAuthRememberedAccountsView *rememberedAccountsView;
@property (nonatomic, strong, readwrite) SpotifyAuthFormView *formView;
@property (nonatomic, strong) SpotifyAuthActionView *actionView;
@property (nonatomic, weak, nullable) UITextField *activeTextField;
@property (nonatomic, assign) CGFloat currentKeyboardOverlap;
@property (nonatomic, assign) BOOL didPlayEntranceAnimation;

@end

@implementation SpotifyAuthView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        _loginMethod = SpotifyAuthLoginMethodPassword;
        [self buildInterface];
        [self observeKeyboard];
        [self setMode:SpotifyAuthModeLogin animated:NO];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)buildInterface {
    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAlways;
    [self addSubview:self.scrollView];

    UITapGestureRecognizer *dismissTap =
        [[UITapGestureRecognizer alloc] initWithTarget:self
                                                action:@selector(handleBackgroundTap:)];
    dismissTap.cancelsTouchesInView = NO;
    dismissTap.delegate = self;
    [self.scrollView addGestureRecognizer:dismissTap];

    UIView *contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.scrollView addSubview:contentView];

    UIStackView *contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 0.0;
    [contentView addSubview:contentStack];

    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];
    [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(32.0);
        make.left.equalTo(contentView).offset(26.0);
        make.right.equalTo(contentView).offset(-26.0);
        make.bottom.equalTo(contentView).offset(-40.0);
    }];

    self.headerView = [[SpotifyAuthHeaderView alloc] initWithFrame:CGRectZero];
    self.modeSelector = [[SpotifyAuthModeSelector alloc] initWithFrame:CGRectZero];
    self.rememberedAccountsView =
        [[SpotifyAuthRememberedAccountsView alloc] initWithFrame:CGRectZero];
    self.rememberedAccountsView.hidden = YES;
    self.formView = [[SpotifyAuthFormView alloc] initWithFrame:CGRectZero];
    self.actionView = [[SpotifyAuthActionView alloc] initWithFrame:CGRectZero];

    [contentStack addArrangedSubview:self.headerView];
    [contentStack addArrangedSubview:self.modeSelector];
    [contentStack addArrangedSubview:self.rememberedAccountsView];
    [contentStack addArrangedSubview:self.formView];
    [contentStack addArrangedSubview:self.actionView];
    [contentStack setCustomSpacing:28.0 afterView:self.headerView];
    [contentStack setCustomSpacing:20.0 afterView:self.modeSelector];
    [contentStack setCustomSpacing:18.0 afterView:self.rememberedAccountsView];
    [contentStack setCustomSpacing:22.0 afterView:self.formView];

    [self.modeSelector mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(46.0);
    }];
    [self bindActions];
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.modeSelector.modeChangedBlock = ^(SpotifyAuthMode mode) {
        [weakSelf applyMode:mode animated:YES];
    };
    self.formView.loginMethodChangedBlock = ^(SpotifyAuthLoginMethod method) {
        [weakSelf applyLoginMethod:method animated:YES];
    };
    self.actionView.submitBlock = ^{
        if (weakSelf.submitBlock) weakSelf.submitBlock();
    };
    self.actionView.footerBlock = ^{
        SpotifyAuthMode mode = weakSelf.mode == SpotifyAuthModeLogin
            ? SpotifyAuthModeRegister
            : SpotifyAuthModeLogin;
        [weakSelf setMode:mode animated:YES];
    };
    self.actionView.forgotPasswordBlock = ^{
        if (weakSelf.forgotPasswordBlock) weakSelf.forgotPasswordBlock();
    };
    self.actionView.qrLoginBlock = ^{
        if (weakSelf.qrLoginBlock) weakSelf.qrLoginBlock();
    };
    self.actionView.guestLoginBlock = ^{
        if (weakSelf.guestLoginBlock) weakSelf.guestLoginBlock();
    };
}

#pragma mark - Background Tap Dismiss

- (void)handleBackgroundTap:(UITapGestureRecognizer *)gesture {
    (void)gesture;
    [self endEditing:YES];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
       shouldReceiveTouch:(UITouch *)touch {
    (void)gestureRecognizer;
    UIView *view = touch.view;
    while (view != nil && view != self.scrollView) {
        if ([view isKindOfClass:[UIControl class]]) {
            return NO;
        }
        view = view.superview;
    }
    return YES;
}

#pragma mark - Keyboard Avoidance

- (void)observeKeyboard {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(keyboardWillChangeFrame:)
                   name:UIKeyboardWillChangeFrameNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(keyboardWillHide:)
                   name:UIKeyboardWillHideNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(textFieldDidBeginEditing:)
                   name:UITextFieldTextDidBeginEditingNotification
                 object:nil];
}

- (void)keyboardWillChangeFrame:(NSNotification *)notification {
    NSDictionary *userInfo = notification.userInfo;
    CGRect keyboardFrame = [userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    CGRect convertedFrame = [self convertRect:keyboardFrame fromView:nil];
    CGFloat overlap = MAX(0.0, CGRectGetMaxY(self.bounds) - CGRectGetMinY(convertedFrame));
    NSTimeInterval duration =
        [userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    if (duration <= 0.0) {
        duration = 0.25;
    }
    UIViewAnimationOptions curveOption =
        ([userInfo[UIKeyboardAnimationCurveUserInfoKey] unsignedIntegerValue] << 16) |
        UIViewAnimationOptionBeginFromCurrentState;

    self.currentKeyboardOverlap = overlap;
    CGFloat extraBottom = overlap > 0.0
        ? (MAX(0.0, overlap - self.safeAreaInsets.bottom) + 96.0)
        : 0.0;

    UIEdgeInsets insets = self.scrollView.contentInset;
    insets.bottom = extraBottom;
    [UIView animateWithDuration:duration
                          delay:0.0
                        options:curveOption
                     animations:^{
        self.scrollView.contentInset = insets;
        self.scrollView.verticalScrollIndicatorInsets = insets;
        if (overlap > 0.0) {
            [self updateScrollOffsetForKeyboardOverlap:overlap];
        } else {
            [self clampScrollOffsetToBounds];
        }
    } completion:nil];
}

- (void)keyboardWillHide:(NSNotification *)notification {
    NSDictionary *userInfo = notification.userInfo;
    NSTimeInterval duration =
        [userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    if (duration <= 0.0) {
        duration = 0.25;
    }
    UIViewAnimationOptions curveOption =
        ([userInfo[UIKeyboardAnimationCurveUserInfoKey] unsignedIntegerValue] << 16) |
        UIViewAnimationOptionBeginFromCurrentState;

    self.currentKeyboardOverlap = 0.0;
    UIEdgeInsets insets = self.scrollView.contentInset;
    insets.bottom = 0.0;
    [UIView animateWithDuration:duration
                          delay:0.0
                        options:curveOption
                     animations:^{
        self.scrollView.contentInset = insets;
        self.scrollView.verticalScrollIndicatorInsets = insets;
        [self clampScrollOffsetToBounds];
    } completion:nil];
}

- (void)textFieldDidBeginEditing:(NSNotification *)notification {
    if (![notification.object isKindOfClass:[UITextField class]]) {
        return;
    }
    UITextField *textField = (UITextField *)notification.object;
    if (![textField isDescendantOfView:self]) {
        return;
    }
    self.activeTextField = textField;
    if (self.currentKeyboardOverlap > 0.0) {
        [UIView animateWithDuration:0.25
                              delay:0.0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut
                         animations:^{
            [self updateScrollOffsetForKeyboardOverlap:self.currentKeyboardOverlap];
        } completion:nil];
    }
}

- (void)updateScrollOffsetForKeyboardOverlap:(CGFloat)overlap {
    if (overlap <= 0.0 || CGRectGetHeight(self.scrollView.bounds) <= 0.0) {
        return;
    }
    [self.scrollView layoutIfNeeded];

    UIView *targetFieldView = self.activeTextField.superview ?: self.activeTextField;
    if (targetFieldView == nil || ![targetFieldView isDescendantOfView:self.scrollView]) {
        return;
    }

    CGRect fieldRect = [targetFieldView convertRect:targetFieldView.bounds
                                             toView:self.scrollView];
    CGRect submitRect = [self.actionView.submitButton convertRect:self.actionView.submitButton.bounds
                                                           toView:self.scrollView];

    CGFloat visibleTopY = self.scrollView.adjustedContentInset.top + 16.0;
    CGFloat visibleBottomY = CGRectGetHeight(self.scrollView.bounds) - overlap - 20.0;
    CGFloat availableHeight = MAX(64.0, visibleBottomY - visibleTopY);

    BOOL canFitFieldAndSubmit =
        !self.actionView.submitButton.hidden &&
        (CGRectGetMaxY(submitRect) - CGRectGetMinY(fieldRect)) <= availableHeight;
    CGFloat targetBottomY = canFitFieldAndSubmit
        ? CGRectGetMaxY(submitRect)
        : (CGRectGetMaxY(fieldRect) + 28.0);

    CGFloat minOffsetY = -self.scrollView.adjustedContentInset.top;
    CGFloat maxOffsetY = MAX(minOffsetY,
                             self.scrollView.contentSize.height +
                             self.scrollView.contentInset.bottom -
                             CGRectGetHeight(self.scrollView.bounds));

    CGFloat desiredOffsetY = MAX(minOffsetY, targetBottomY - visibleBottomY);
    CGFloat maxAllowedForFieldTop = MAX(minOffsetY, CGRectGetMinY(fieldRect) - visibleTopY);
    desiredOffsetY = MIN(desiredOffsetY, maxAllowedForFieldTop);
    desiredOffsetY = MIN(maxOffsetY, MAX(minOffsetY, desiredOffsetY));

    self.scrollView.contentOffset = CGPointMake(self.scrollView.contentOffset.x, desiredOffsetY);
}

- (void)clampScrollOffsetToBounds {
    CGFloat minOffsetY = -self.scrollView.adjustedContentInset.top;
    CGFloat maxOffsetY = MAX(minOffsetY,
                             self.scrollView.contentSize.height +
                             self.scrollView.contentInset.bottom -
                             CGRectGetHeight(self.scrollView.bounds));
    CGFloat currentY = self.scrollView.contentOffset.y;
    CGFloat clampedY = MIN(maxOffsetY, MAX(minOffsetY, currentY));
    if (fabs(clampedY - currentY) > 0.5) {
        self.scrollView.contentOffset = CGPointMake(self.scrollView.contentOffset.x, clampedY);
    }
}

#pragma mark - Mode & Login Method

- (void)setMode:(SpotifyAuthMode)mode animated:(BOOL)animated {
    [self.modeSelector setMode:mode];
    [self applyMode:mode animated:animated];
}

- (void)setLoginMethod:(SpotifyAuthLoginMethod)loginMethod animated:(BOOL)animated {
    [self applyLoginMethod:loginMethod animated:animated];
}

- (void)applyLoginMethod:(SpotifyAuthLoginMethod)loginMethod animated:(BOOL)animated {
    self.loginMethod = loginMethod;
    BOOL isRegister = self.mode == SpotifyAuthModeRegister;
    if (animated) {
        [UIView animateWithDuration:0.22
                              delay:0.0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut
                         animations:^{
            [self.headerView setRegisterMode:isRegister loginMethod:loginMethod];
            [self.formView setRegisterMode:isRegister loginMethod:loginMethod];
            [self.actionView setRegisterMode:isRegister loginMethod:loginMethod];
            [self layoutIfNeeded];
        } completion:nil];
    } else {
        [self.headerView setRegisterMode:isRegister loginMethod:loginMethod];
        [self.formView setRegisterMode:isRegister loginMethod:loginMethod];
        [self.actionView setRegisterMode:isRegister loginMethod:loginMethod];
    }
    [self endEditing:YES];
    if (self.loginMethodChangedBlock) {
        self.loginMethodChangedBlock(loginMethod);
    }
}

- (void)applyMode:(SpotifyAuthMode)mode animated:(BOOL)animated {
    if (animated && mode != self.mode) {
        self.mode = mode;
        [UIView animateWithDuration:0.12 animations:^{
            self.formView.alpha = 0.42;
            self.actionView.alpha = 0.55;
            self.formView.transform = CGAffineTransformMakeTranslation(0.0, -5.0);
        } completion:^(BOOL finished) {
            (void)finished;
            [self updateModeContent:mode];
            self.formView.transform = CGAffineTransformMakeTranslation(0.0, 12.0);
            [self layoutIfNeeded];
            [UIView animateWithDuration:0.42
                                  delay:0.0
                 usingSpringWithDamping:0.82
                  initialSpringVelocity:0.5
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{
                self.formView.alpha = 1.0;
                self.actionView.alpha = 1.0;
                self.formView.transform = CGAffineTransformIdentity;
            } completion:nil];
        }];
        return;
    }

    [self updateModeContent:mode];
    if (animated) {
        [UIView animateWithDuration:0.2 animations:^{
            [self layoutIfNeeded];
        }];
    }
}

- (void)updateModeContent:(SpotifyAuthMode)mode {
    self.mode = mode;
    BOOL isRegister = mode == SpotifyAuthModeRegister;
    [self.headerView setRegisterMode:isRegister loginMethod:self.loginMethod];
    [self.formView setRegisterMode:isRegister loginMethod:self.loginMethod];
    [self.actionView setRegisterMode:isRegister loginMethod:self.loginMethod];
    [self updateRememberedAccountsVisibility];
    [self endEditing:YES];
    if (self.modeChangedBlock) {
        self.modeChangedBlock(mode);
    }
}

- (void)refreshRememberedAccountsVisibility {
    [self updateRememberedAccountsVisibility];
}

- (void)updateRememberedAccountsVisibility {
    self.rememberedAccountsView.hidden =
        (self.mode == SpotifyAuthModeRegister) || !self.rememberedAccountsView.hasAccounts;
}

- (void)showMessage:(NSString *)message isError:(BOOL)isError {
    [self.actionView showMessage:message isError:isError];
}

- (void)clearMessage {
    [self.actionView clearMessage];
}

- (void)setSubmitting:(BOOL)submitting {
    [self.actionView setSubmitting:submitting
                      registerMode:self.mode == SpotifyAuthModeRegister
                       loginMethod:self.loginMethod];
}

- (void)playEntranceAnimation {
    if (self.didPlayEntranceAnimation) {
        return;
    }
    self.didPlayEntranceAnimation = YES;
    NSMutableArray<UIView *> *views = [NSMutableArray arrayWithObjects:
        self.headerView,
        self.modeSelector,
        nil];
    if (!self.rememberedAccountsView.hidden) {
        [views addObject:self.rememberedAccountsView];
    }
    [views addObject:self.formView];
    [views addObject:self.actionView];
    for (UIView *view in views) {
        view.alpha = 0.0;
        view.transform = CGAffineTransformMakeTranslation(0.0, 18.0);
    }
    [views enumerateObjectsUsingBlock:^(UIView *view, NSUInteger index, BOOL *stop) {
        (void)stop;
        [UIView animateWithDuration:0.52
                              delay:0.055 * index
             usingSpringWithDamping:0.84
              initialSpringVelocity:0.4
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            view.alpha = 1.0;
            view.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

@end
