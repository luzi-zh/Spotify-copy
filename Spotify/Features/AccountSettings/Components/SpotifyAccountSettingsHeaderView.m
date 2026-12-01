//
//  SpotifyAccountSettingsHeaderView.m
//  Spotify
//

#import "SpotifyAccountSettingsHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountSettingsHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation SpotifyAccountSettingsHeaderView

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildViewWithTitle:title subtitle:subtitle];
    }
    return self;
}

- (void)buildViewWithTitle:(NSString *)title subtitle:(NSString *)subtitle {
    UIButton *backButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [backButton setImage:[SpotifyTheme symbolNamed:@"chevron.left"
                                              size:18.0
                                            weight:UIImageSymbolWeightSemibold]
                forState:UIControlStateNormal];
    backButton.tintColor = [SpotifyTheme primaryText];
    backButton.backgroundColor = [SpotifyTheme subtleSurface];
    backButton.layer.cornerRadius = 17.0;
    backButton.accessibilityLabel = @"返回账户";
    [backButton addTarget:self
                   action:@selector(backTapped:)
         forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:backButton];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:22.0 weight:UIFontWeightBold];
    [self addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font =
        [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 2;
    [self addSubview:_subtitleLabel];

    [backButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.equalTo(self);
        make.width.height.mas_equalTo(34.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(backButton.mas_right).offset(11.0);
        make.right.equalTo(self);
        make.centerY.equalTo(backButton);
        make.height.mas_equalTo(31.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self);
        make.right.equalTo(self);
        make.top.equalTo(backButton.mas_bottom).offset(9.0);
        make.bottom.equalTo(self);
    }];
    [self updateWithTitle:title subtitle:subtitle];
}

- (void)updateWithTitle:(NSString *)title subtitle:(NSString *)subtitle {
    self.titleLabel.text = title;
    self.subtitleLabel.text = subtitle;
}

- (void)backTapped:(id)sender {
    if (self.backBlock) {
        self.backBlock();
    }
}

@end
