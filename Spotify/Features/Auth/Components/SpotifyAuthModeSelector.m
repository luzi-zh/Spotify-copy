//
//  SpotifyAuthModeSelector.m
//  Spotify
//

#import "SpotifyAuthModeSelector.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthModeSelector ()

@property (nonatomic, assign, readwrite) SpotifyAuthMode mode;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UIButton *registerButton;

@end

@implementation SpotifyAuthModeSelector

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [SpotifyTheme subtleSurface];
        self.layer.cornerRadius = 12.0;

        _loginButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_loginButton setTitle:@"登录" forState:UIControlStateNormal];
        _loginButton.titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightBold];
        _loginButton.tag = SpotifyAuthModeLogin;
        _loginButton.layer.cornerRadius = 9.0;
        [_loginButton addTarget:self
                         action:@selector(modeTapped:)
               forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_loginButton];

        _registerButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_registerButton setTitle:@"注册" forState:UIControlStateNormal];
        _registerButton.titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightBold];
        _registerButton.tag = SpotifyAuthModeRegister;
        _registerButton.layer.cornerRadius = 9.0;
        [_registerButton addTarget:self
                            action:@selector(modeTapped:)
                  forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_registerButton];

        [_loginButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.top.bottom.equalTo(self).insets(UIEdgeInsetsMake(4.0, 4.0, 4.0, 0.0));
            make.width.equalTo(_registerButton);
        }];
        [_registerButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.top.bottom.equalTo(self).insets(UIEdgeInsetsMake(4.0, 0.0, 4.0, 4.0));
            make.left.equalTo(_loginButton.mas_right).offset(4.0);
        }];
        [self setMode:SpotifyAuthModeLogin];
    }
    return self;
}

- (void)setMode:(SpotifyAuthMode)mode {
    _mode = mode;
    BOOL registerSelected = mode == SpotifyAuthModeRegister;
    self.loginButton.backgroundColor =
        registerSelected ? UIColor.clearColor : [SpotifyTheme elevatedSurface];
    self.registerButton.backgroundColor =
        registerSelected ? [SpotifyTheme elevatedSurface] : UIColor.clearColor;
    [self.loginButton setTitleColor:registerSelected ? [SpotifyTheme secondaryText] : [SpotifyTheme primaryText]
                           forState:UIControlStateNormal];
    [self.registerButton setTitleColor:registerSelected ? [SpotifyTheme primaryText] : [SpotifyTheme secondaryText]
                               forState:UIControlStateNormal];
}

- (void)modeTapped:(UIButton *)sender {
    SpotifyAuthMode mode = (SpotifyAuthMode)sender.tag;
    if (mode == self.mode) {
        return;
    }
    [self setMode:mode];
    if (self.modeChangedBlock) {
        self.modeChangedBlock(mode);
    }
}

@end
