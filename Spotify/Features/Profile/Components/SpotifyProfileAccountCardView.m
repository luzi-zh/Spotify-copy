//
//  SpotifyProfileAccountCardView.m
//  Spotify
//

#import "SpotifyProfileAccountCardView.h"
#import "SpotifyAvatarView.h"
#import "SpotifySessionManager.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyProfileAccountCardView ()

@property (nonatomic, strong) SpotifyAvatarView *avatarView;
@property (nonatomic, strong) UILabel *nameLabel;

@end

@implementation SpotifyProfileAccountCardView

- (instancetype)initWithDisplayName:(NSString *)displayName
                            account:(nullable NSString *)account
                            isGuest:(BOOL)isGuest
                         likedCount:(NSInteger)likedCount
                      playlistCount:(NSInteger)playlistCount
                     followingCount:(NSInteger)followingCount {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        (void)likedCount;
        (void)playlistCount;
        (void)followingCount;
        self.axis = UILayoutConstraintAxisVertical;
        self.alignment = UIStackViewAlignmentFill;
        self.spacing = 14.0;
        [self addArrangedSubview:[self makeSummaryRow:displayName
                                              account:account
                                              isGuest:isGuest]];
        if (isGuest) {
            UIView *upgradeButton = [self makeUpgradeButton];
            [self addArrangedSubview:upgradeButton];
            [upgradeButton mas_makeConstraints:^(MASConstraintMaker *make) {
                make.height.mas_equalTo(42.0);
            }];
        }
    }
    return self;
}

- (UIView *)makeSummaryRow:(NSString *)displayName
                   account:(NSString *)account
                   isGuest:(BOOL)isGuest {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UIControl *avatarButton = [[UIControl alloc] initWithFrame:CGRectZero];
    avatarButton.isAccessibilityElement = YES;
    avatarButton.accessibilityTraits = UIAccessibilityTraitButton;
    avatarButton.accessibilityLabel = @"更换头像";
    [avatarButton addTarget:self
                     action:@selector(avatarTapped:)
           forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:avatarButton];

    SpotifyAvatarView *avatar = [[SpotifyAvatarView alloc] initWithFrame:CGRectZero];
    avatar.showsEditBadge = YES;
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    [avatar configureWithDisplayName:displayName
                         avatarImage:session.customAvatarImage
                     avatarURLString:session.avatarURLString];
    [avatarButton addSubview:avatar];
    self.avatarView = avatar;

    UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    nameLabel.text = displayName;
    nameLabel.textColor = [SpotifyTheme primaryText];
    nameLabel.font = [SpotifyTheme fontOfSize:19.0 weight:UIFontWeightBold];
    [container addSubview:nameLabel];
    self.nameLabel = nameLabel;

    UILabel *detailLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    detailLabel.text = isGuest ? @"游客模式"
                               : (account.length > 0 ? account : @"本地账号");
    detailLabel.textColor = [SpotifyTheme secondaryText];
    detailLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    detailLabel.numberOfLines = 1;
    [container addSubview:detailLabel];

    [avatarButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.width.height.mas_equalTo(52.0);
    }];
    [avatar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(avatarButton);
    }];
    [nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(avatarButton.mas_right).offset(14.0);
        make.right.equalTo(container);
        make.top.equalTo(avatarButton).offset(5.0);
        make.height.mas_equalTo(24.0);
    }];
    [detailLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(nameLabel);
        make.right.equalTo(container);
        make.top.equalTo(nameLabel.mas_bottom).offset(2.0);
        make.height.mas_equalTo(17.0);
    }];
    [container mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(52.0);
    }];
    return container;
}

- (void)updateDisplayName:(NSString *)displayName
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString {
    self.nameLabel.text = displayName;
    [self.avatarView configureWithDisplayName:displayName
                                  avatarImage:avatarImage
                              avatarURLString:avatarURLString];
}

- (UIView *)makeUpgradeButton {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.backgroundColor = [SpotifyTheme primaryText];
    [button setTitleColor:[SpotifyTheme background] forState:UIControlStateNormal];
    [button setTitle:@"登录或注册" forState:UIControlStateNormal];
    button.titleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightBold];
    button.layer.cornerRadius = 21.0;
    button.accessibilityLabel = @"登录或注册";
    [button addTarget:self
                action:@selector(upgradeTapped:)
      forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)avatarTapped:(id)sender {
    if (self.avatarTappedBlock) self.avatarTappedBlock();
}

- (void)upgradeTapped:(id)sender {
    if (self.upgradeBlock) self.upgradeBlock();
}

@end
