//
//  SpotifyAuthFieldView.m
//  Spotify
//

#import "SpotifyAuthFieldView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthFieldView ()

@property (nonatomic, strong, readwrite) UITextField *textField;
@property (nonatomic, strong, readwrite) UIImageView *iconView;
@property (nonatomic, strong, readwrite, nullable) UIButton *secureToggleButton;

@end

@implementation SpotifyAuthFieldView

- (instancetype)initWithPlaceholder:(NSString *)placeholder
                              symbol:(NSString *)symbol
                            secure:(BOOL)secure {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = [SpotifyTheme subtleSurface];
        self.layer.cornerRadius = 12.0;
        self.layer.borderWidth = 1.0;
        [self updateBorderColor];

        _iconView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:symbol size:17.0 weight:UIImageSymbolWeightMedium]];
        _iconView.tintColor = [SpotifyTheme secondaryText];
        _iconView.contentMode = UIViewContentModeCenter;
        [self addSubview:_iconView];

        _textField = [[UITextField alloc] initWithFrame:CGRectZero];
        _textField.textColor = [SpotifyTheme primaryText];
        _textField.tintColor = [SpotifyTheme brandGreen];
        _textField.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightRegular];
        _textField.keyboardAppearance = UIKeyboardAppearanceDefault;
        _textField.autocorrectionType = UITextAutocorrectionTypeNo;
        _textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
        _textField.secureTextEntry = secure;
        _textField.clearButtonMode = secure ? UITextFieldViewModeNever : UITextFieldViewModeWhileEditing;
        _textField.attributedPlaceholder =
            [[NSAttributedString alloc] initWithString:placeholder
                                            attributes:@{
                NSForegroundColorAttributeName: [SpotifyTheme secondaryText],
                NSFontAttributeName: [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightRegular]
            }];
        [_textField addTarget:self
                       action:@selector(editingBegan:)
             forControlEvents:UIControlEventEditingDidBegin];
        [_textField addTarget:self
                       action:@selector(editingEnded:)
             forControlEvents:UIControlEventEditingDidEnd];
        [self addSubview:_textField];

        [_iconView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self).offset(16.0);
            make.centerY.equalTo(self);
            make.width.height.mas_equalTo(22.0);
        }];

        if (secure) {
            _secureToggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
            [_secureToggleButton setImage:
                [SpotifyTheme symbolNamed:@"eye.slash" size:16.0 weight:UIImageSymbolWeightMedium]
                                  forState:UIControlStateNormal];
            _secureToggleButton.tintColor = [SpotifyTheme secondaryText];
            _secureToggleButton.accessibilityLabel = @"显示密码";
            [_secureToggleButton addTarget:self
                                    action:@selector(togglePasswordVisibility:)
                          forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:_secureToggleButton];

            [_secureToggleButton mas_makeConstraints:^(MASConstraintMaker *make) {
                make.right.equalTo(self).offset(-8.0);
                make.centerY.equalTo(self);
                make.width.height.mas_equalTo(38.0);
            }];
            [_textField mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(_iconView.mas_right).offset(12.0);
                make.right.equalTo(_secureToggleButton.mas_left).offset(-4.0);
                make.top.bottom.equalTo(self);
            }];
        } else {
            [_textField mas_makeConstraints:^(MASConstraintMaker *make) {
                make.left.equalTo(_iconView.mas_right).offset(12.0);
                make.right.equalTo(self).offset(-14.0);
                make.top.bottom.equalTo(self);
            }];
        }
    }
    return self;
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

- (void)togglePasswordVisibility:(UIButton *)sender {
    self.textField.secureTextEntry = !self.textField.secureTextEntry;
    NSString *symbol = self.textField.secureTextEntry ? @"eye.slash" : @"eye";
    [sender setImage:[SpotifyTheme symbolNamed:symbol
                                          size:16.0
                                        weight:UIImageSymbolWeightMedium]
            forState:UIControlStateNormal];
    sender.accessibilityLabel = self.textField.secureTextEntry ? @"显示密码" : @"隐藏密码";
}

@end
