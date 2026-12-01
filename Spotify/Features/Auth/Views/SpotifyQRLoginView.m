//
//  SpotifyQRLoginView.m
//  Spotify
//

#import "SpotifyQRLoginView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyQRLoginView ()

@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UIImageView *qrImageView;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIActivityIndicatorView *loadingIndicator;
@property (nonatomic, strong) UIButton *retryButton;

@end

@implementation SpotifyQRLoginView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildInterface];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
    card.backgroundColor = [SpotifyTheme elevatedSurface];
    card.layer.cornerRadius = 24.0;
    card.layer.borderWidth = 1.0;
    [self addSubview:card];
    self.cardView = card;
    [self updateCardBorderColor];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"扫码登录";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font =
        [SpotifyTheme fontOfSize:26.0 weight:UIFontWeightHeavy];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:titleLabel];

    UILabel *subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    subtitleLabel.text = @"打开网易云音乐 App 扫一扫";
    subtitleLabel.textColor = [SpotifyTheme secondaryText];
    subtitleLabel.font =
        [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    subtitleLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:subtitleLabel];

    UIView *qrContainer = [[UIView alloc] initWithFrame:CGRectZero];
    qrContainer.backgroundColor = UIColor.whiteColor;
    qrContainer.layer.cornerRadius = 14.0;
    [card addSubview:qrContainer];

    self.qrImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.qrImageView.contentMode = UIViewContentModeScaleAspectFit;
    [qrContainer addSubview:self.qrImageView];

    self.loadingIndicator = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleLarge];
    self.loadingIndicator.color = [SpotifyTheme colorWithHex:0x121212 alpha:1.0];
    [qrContainer addSubview:self.loadingIndicator];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.text = @"正在生成登录二维码…";
    self.statusLabel.textColor = [SpotifyTheme secondaryText];
    self.statusLabel.font =
        [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightMedium];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 2;
    [card addSubview:self.statusLabel];

    self.retryButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.retryButton.backgroundColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.12];
    self.retryButton.layer.cornerRadius = 9.0;
    [self.retryButton setTitle:@"刷新二维码" forState:UIControlStateNormal];
    [self.retryButton setTitleColor:[SpotifyTheme brandGreen]
                           forState:UIControlStateNormal];
    self.retryButton.titleLabel.font =
        [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightBold];
    self.retryButton.hidden = YES;
    [self.retryButton addTarget:self
                         action:@selector(retryTapped:)
               forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:self.retryButton];

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeButton setImage:[SpotifyTheme symbolNamed:@"xmark"
                                               size:18.0
                                             weight:UIImageSymbolWeightSemibold]
                 forState:UIControlStateNormal];
    closeButton.tintColor = [SpotifyTheme primaryText];
    closeButton.backgroundColor = [SpotifyTheme subtleSurface];
    closeButton.layer.cornerRadius = 20.0;
    closeButton.accessibilityLabel = @"关闭扫码登录";
    [closeButton addTarget:self
                    action:@selector(closeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:closeButton];

    [card mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self);
        make.left.equalTo(self).offset(24.0);
        make.right.equalTo(self).offset(-24.0);
        make.height.mas_equalTo(470.0);
    }];
    [closeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-20.0);
        make.top.equalTo(self.mas_safeAreaLayoutGuideTop).offset(8.0);
        make.width.height.mas_equalTo(40.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(card).offset(28.0);
        make.left.right.equalTo(card).insets(UIEdgeInsetsMake(0.0, 20.0, 0.0, 20.0));
        make.height.mas_equalTo(36.0);
    }];
    [subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(titleLabel.mas_bottom).offset(2.0);
        make.left.right.equalTo(card).insets(UIEdgeInsetsMake(0.0, 20.0, 0.0, 20.0));
        make.height.mas_equalTo(20.0);
    }];
    [qrContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(subtitleLabel.mas_bottom).offset(22.0);
        make.centerX.equalTo(card);
        make.width.height.mas_equalTo(232.0);
    }];
    [self.qrImageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(qrContainer).insets(UIEdgeInsetsMake(12.0, 12.0, 12.0, 12.0));
    }];
    [self.loadingIndicator mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(qrContainer);
    }];
    [self.statusLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(qrContainer.mas_bottom).offset(16.0);
        make.left.right.equalTo(card).insets(UIEdgeInsetsMake(0.0, 24.0, 0.0, 24.0));
        make.height.mas_equalTo(38.0);
    }];
    [self.retryButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.statusLabel.mas_bottom).offset(10.0);
        make.centerX.equalTo(card);
        make.width.mas_equalTo(132.0);
        make.height.mas_equalTo(38.0);
    }];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateCardBorderColor];
    }
}

- (void)updateCardBorderColor {
    self.cardView.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
}

- (void)setQRCodeImageData:(NSData *)imageData {
    self.qrImageView.image = imageData.length > 0
        ? [UIImage imageWithData:imageData]
        : nil;
}

- (void)setStatusText:(NSString *)statusText {
    self.statusLabel.text = statusText;
}

- (void)setLoading:(BOOL)loading {
    if (loading) {
        [self.loadingIndicator startAnimating];
    } else {
        [self.loadingIndicator stopAnimating];
    }
    self.qrImageView.alpha = loading ? 0.30 : 1.0;
}

- (void)showRetryButton:(BOOL)showRetryButton {
    self.retryButton.hidden = !showRetryButton;
}

- (void)closeTapped:(id)sender {
    if (self.closeBlock) {
        self.closeBlock();
    }
}

- (void)retryTapped:(id)sender {
    if (self.retryBlock) {
        self.retryBlock();
    }
}

@end
