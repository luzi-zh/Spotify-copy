//
//  SpotifyAuthCodeFieldView.m
//  Spotify
//

#import "SpotifyAuthCodeFieldView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthCodeFieldView ()

@property (nonatomic, strong, readwrite) UITextField *textField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong, nullable) NSTimer *countdownTimer;
@property (nonatomic, assign) NSInteger remainingSeconds;
@property (nonatomic, assign) BOOL sendingCode;

@end

@implementation SpotifyAuthCodeFieldView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)dealloc {
    [self.countdownTimer invalidate];
}

- (void)buildView {
    self.backgroundColor = [SpotifyTheme subtleSurface];
    self.layer.cornerRadius = 12.0;
    self.layer.borderWidth = 1.0;
    [self updateBorderColor];

    UIImageView *iconView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"number.square"
                            size:17.0
                          weight:UIImageSymbolWeightMedium]];
    iconView.tintColor = [SpotifyTheme secondaryText];
    iconView.contentMode = UIViewContentModeCenter;
    [self addSubview:iconView];

    _textField = [[UITextField alloc] initWithFrame:CGRectZero];
    _textField.textColor = [SpotifyTheme primaryText];
    _textField.tintColor = [SpotifyTheme brandGreen];
    _textField.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightRegular];
    _textField.keyboardAppearance = UIKeyboardAppearanceDefault;
    _textField.keyboardType = UIKeyboardTypeNumberPad;
    _textField.textContentType = UITextContentTypeOneTimeCode;
    _textField.clearButtonMode = UITextFieldViewModeWhileEditing;
    _textField.attributedPlaceholder =
        [[NSAttributedString alloc] initWithString:@"短信验证码"
                                        attributes:@{
            NSForegroundColorAttributeName: [SpotifyTheme secondaryText],
            NSFontAttributeName:
                [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightRegular]
        }];
    [_textField addTarget:self
                   action:@selector(editingBegan:)
         forControlEvents:UIControlEventEditingDidBegin];
    [_textField addTarget:self
                   action:@selector(editingEnded:)
         forControlEvents:UIControlEventEditingDidEnd];
    [self addSubview:_textField];

    _sendButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _sendButton.backgroundColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.12];
    _sendButton.layer.cornerRadius = 7.0;
    [_sendButton setTitle:@"发送验证码" forState:UIControlStateNormal];
    [_sendButton setTitleColor:[SpotifyTheme brandGreen]
                      forState:UIControlStateNormal];
    [_sendButton setTitleColor:[SpotifyTheme tertiaryText]
                      forState:UIControlStateDisabled];
    _sendButton.titleLabel.font =
        [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightSemibold];
    [_sendButton addTarget:self
                    action:@selector(sendTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_sendButton];

    [iconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(16.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(22.0);
    }];
    [_sendButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-8.0);
        make.centerY.equalTo(self);
        make.width.mas_equalTo(92.0);
        make.height.mas_equalTo(36.0);
    }];
    [_textField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(iconView.mas_right).offset(12.0);
        make.right.equalTo(_sendButton.mas_left).offset(-8.0);
        make.top.bottom.equalTo(self);
    }];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateBorderColor];
    }
}

- (void)updateBorderColor {
    UIColor *color = self.textField.isFirstResponder
        ? [SpotifyTheme brandGreen]
        : [SpotifyTheme separator];
    self.layer.borderColor =
        [color resolvedColorWithTraitCollection:self.traitCollection].CGColor;
}

- (void)editingBegan:(UITextField *)textField {
    [self updateBorderColor];
}

- (void)editingEnded:(UITextField *)textField {
    [self updateBorderColor];
}

- (void)sendTapped:(UIButton *)sender {
    if (self.sendCodeBlock) {
        self.sendCodeBlock();
    }
}

- (void)setSendingCode:(BOOL)sendingCode {
    _sendingCode = sendingCode;
    [self updateSendButton];
}

- (void)startCountdownFromSeconds:(NSInteger)seconds {
    [self.countdownTimer invalidate];
    self.remainingSeconds = MAX(1, seconds);
    self.sendButton.enabled = NO;
    [self updateSendButton];

    __weak typeof(self) weakSelf = self;
    self.countdownTimer =
        [NSTimer scheduledTimerWithTimeInterval:1.0
                                        repeats:YES
                                          block:^(NSTimer *timer) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            [timer invalidate];
            return;
        }
        self.remainingSeconds--;
        if (self.remainingSeconds <= 0) {
            [self stopCountdown];
            return;
        }
        [self updateSendButton];
    }];
}

- (void)stopCountdown {
    [self.countdownTimer invalidate];
    self.countdownTimer = nil;
    self.remainingSeconds = 0;
    [self updateSendButton];
}

- (void)updateSendButton {
    if (self.sendingCode) {
        self.sendButton.enabled = NO;
        [self.sendButton setTitle:@"发送中…" forState:UIControlStateNormal];
    } else if (self.remainingSeconds > 0) {
        self.sendButton.enabled = NO;
        [self.sendButton setTitle:
            [NSString stringWithFormat:@"%lds 后重发",
             (long)self.remainingSeconds]
                         forState:UIControlStateNormal];
    } else {
        self.sendButton.enabled = YES;
        [self.sendButton setTitle:@"发送验证码" forState:UIControlStateNormal];
    }
}

@end
