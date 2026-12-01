//
//  SpotifyAuthHeaderView.m
//  Spotify
//

#import "SpotifyAuthHeaderView.h"
#import "SpotifyLogoView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAuthHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation SpotifyAuthHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.axis = UILayoutConstraintAxisVertical;
        self.alignment = UIStackViewAlignmentFill;
        self.spacing = 24.0;

        UIView *brandRow = [self makeBrandRow];
        UIStackView *heroStack = [self makeHeroStack];
        [self addArrangedSubview:brandRow];
        [self addArrangedSubview:heroStack];

        [brandRow mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(40.0);
        }];
        [self setRegisterMode:NO loginMethod:SpotifyAuthLoginMethodPassword];
    }
    return self;
}

- (UIView *)makeBrandRow {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UIStackView *brandStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    brandStack.axis = UILayoutConstraintAxisHorizontal;
    brandStack.alignment = UIStackViewAlignmentCenter;
    brandStack.spacing = 10.0;
    [container addSubview:brandStack];

    SpotifyLogoView *logoView = [[SpotifyLogoView alloc] initWithFrame:CGRectZero];
    [brandStack addArrangedSubview:logoView];

    UILabel *brandLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    brandLabel.text = @"Spotify";
    brandLabel.textColor = [SpotifyTheme primaryText];
    brandLabel.font = [SpotifyTheme fontOfSize:24.0 weight:UIFontWeightHeavy];
    [brandStack addArrangedSubview:brandLabel];

    [logoView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [brandStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(container);
    }];
    return container;
}

- (UIStackView *)makeHeroStack {
    UIStackView *heroStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    heroStack.axis = UILayoutConstraintAxisVertical;
    heroStack.alignment = UIStackViewAlignmentFill;
    heroStack.spacing = 8.0;

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:28.0 weight:UIFontWeightHeavy];
    _titleLabel.numberOfLines = 1;
    [heroStack addArrangedSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 2;
    [heroStack addArrangedSubview:_subtitleLabel];

    return heroStack;
}

- (void)setRegisterMode:(BOOL)registerMode {
    [self setRegisterMode:registerMode loginMethod:SpotifyAuthLoginMethodPassword];
}

- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod {
    self.titleLabel.text = registerMode ? @"创建你的账号" : @"欢迎回来";
    if (registerMode) {
        self.subtitleLabel.text = @"验证手机号创建本地账号，歌单与偏好保存在本机";
    } else if (loginMethod == SpotifyAuthLoginMethodPassword) {
        self.subtitleLabel.text = @"使用手机号和密码登录本地账号";
    } else {
        self.subtitleLabel.text = @"使用手机短信验证码登录本地账号";
    }
}

@end
