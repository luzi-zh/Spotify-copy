//
//  SpotifyProfileDrawerContentView.m
//  Spotify
//

#import "SpotifyProfileDrawerContentView.h"
#import "SpotifyProfileAccountCardView.h"
#import "SpotifyProfileMenuItem.h"
#import "SpotifyProfileMenuRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyProfileDrawerContentView ()

@property (nonatomic, strong) SpotifyProfileAccountCardView *accountCard;

@end

@implementation SpotifyProfileDrawerContentView

- (instancetype)initWithDisplayName:(NSString *)displayName
                            account:(NSString *)account
                            isGuest:(BOOL)isGuest
                         likedCount:(NSInteger)likedCount
                      playlistCount:(NSInteger)playlistCount
                     followingCount:(NSInteger)followingCount {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        [self buildInterfaceWithDisplayName:displayName
                                    account:account
                                    isGuest:isGuest
                                 likedCount:likedCount
                              playlistCount:playlistCount
                             followingCount:followingCount];
    }
    return self;
}

- (void)buildInterfaceWithDisplayName:(NSString *)displayName
                              account:(NSString *)account
                              isGuest:(BOOL)isGuest
                           likedCount:(NSInteger)likedCount
                        playlistCount:(NSInteger)playlistCount
                       followingCount:(NSInteger)followingCount {
    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAlways;
    [self addSubview:scrollView];

    UIStackView *contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 20.0;
    [scrollView addSubview:contentStack];

    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *contentGuide = scrollView.contentLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [contentStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor constant:14.0],
        [contentStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:18.0],
        [contentStack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-18.0],
        [contentStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor constant:-28.0],
        [contentStack.widthAnchor constraintEqualToAnchor:self.widthAnchor constant:-36.0]
    ]];

    UIView *navigationRow = [self makeNavigationRow];
    SpotifyProfileAccountCardView *accountCard =
        [[SpotifyProfileAccountCardView alloc] initWithDisplayName:displayName
                                                           account:account
                                                           isGuest:isGuest
                                                        likedCount:likedCount
                                                     playlistCount:playlistCount
                                                    followingCount:followingCount];
    __weak typeof(self) weakSelf = self;
    accountCard.avatarTappedBlock = ^{
        if (weakSelf.avatarTappedBlock) weakSelf.avatarTappedBlock();
    };
    accountCard.upgradeBlock = ^{
        if (weakSelf.switchAccountBlock) weakSelf.switchAccountBlock();
    };
    accountCard.likesBlock = ^{
        if (weakSelf.likedContentBlock) weakSelf.likedContentBlock();
    };
    accountCard.playlistsBlock = ^{
        if (weakSelf.playlistsBlock) weakSelf.playlistsBlock();
    };
    accountCard.followingBlock = ^{
        if (weakSelf.followingBlock) weakSelf.followingBlock();
    };
    self.accountCard = accountCard;

    [contentStack addArrangedSubview:navigationRow];
    [contentStack addArrangedSubview:accountCard];
    [contentStack setCustomSpacing:14.0 afterView:navigationRow];
    [contentStack setCustomSpacing:24.0 afterView:accountCard];

    NSString *likedBadge =
        [NSString stringWithFormat:@"%ld", (long)likedCount];
    NSString *playlistBadge =
        [NSString stringWithFormat:@"%ld", (long)playlistCount];
    NSString *followingBadge =
        [NSString stringWithFormat:@"%ld", (long)followingCount];
    [self addMenuSectionWithTitle:@"你的内容"
                            items:@[
        [self item:@"喜欢" symbol:@"heart" badge:likedBadge],
        [self item:@"歌单" symbol:@"music.note.list" badge:playlistBadge],
        [self item:@"关注" symbol:@"person.2" badge:followingBadge]
    ] toStack:contentStack];

    [self addMenuSectionWithTitle:@"账户"
                            items:@[
        [self item:@"个人资料" symbol:@"person.crop.circle"],
        [self item:@"账号与安全" symbol:@"lock.shield"]
    ] toStack:contentStack];

    NSString *appearanceBadge = [SpotifyTheme isLightAppearance] ? @"白色" : @"深色";
    [self addMenuSectionWithTitle:@"设置"
                            items:@[
        [self item:@"通知与消息" symbol:@"bell"],
        [self item:@"外观与语言" symbol:@"circle.lefthalf.filled" badge:appearanceBadge],
        [self item:@"存储与下载" symbol:@"arrow.down.circle"]
    ] toStack:contentStack];

    UIView *footer = [self makeFooterWithGuestMode:isGuest];
    [contentStack addArrangedSubview:footer];
}

- (UIView *)makeNavigationRow {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"账户";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:19.0 weight:UIFontWeightBold];
    [container addSubview:titleLabel];

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    closeButton.backgroundColor = [SpotifyTheme subtleSurface];
    closeButton.layer.cornerRadius = 16.0;
    [closeButton setImage:[SpotifyTheme symbolNamed:@"xmark"
                                              size:13.0
                                            weight:UIImageSymbolWeightSemibold]
                forState:UIControlStateNormal];
    closeButton.tintColor = [SpotifyTheme primaryText];
    closeButton.accessibilityLabel = @"关闭账户抽屉";
    [closeButton addTarget:self
                    action:@selector(closeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:closeButton];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.height.mas_equalTo(26.0);
    }];
    [closeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
        make.width.height.mas_equalTo(32.0);
    }];
    [container mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(36.0);
    }];
    return container;
}

- (SpotifyProfileMenuItem *)item:(NSString *)title
                          symbol:(NSString *)symbol {
    return [SpotifyProfileMenuItem itemWithTitle:title
                                        subtitle:nil
                                          symbol:symbol
                                           badge:nil
                                     destructive:NO];
}

- (SpotifyProfileMenuItem *)item:(NSString *)title
                          symbol:(NSString *)symbol
                           badge:(NSString *)badge {
    return [SpotifyProfileMenuItem itemWithTitle:title
                                        subtitle:nil
                                          symbol:symbol
                                           badge:badge
                                     destructive:NO];
}

- (void)addMenuSectionWithTitle:(NSString *)title
                          items:(NSArray<SpotifyProfileMenuItem *> *)items
                        toStack:(UIStackView *)stack {
    UIStackView *sectionStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    sectionStack.axis = UILayoutConstraintAxisVertical;
    sectionStack.spacing = 6.0;

    UIView *headerContainer = [[UIView alloc] initWithFrame:CGRectZero];
    UILabel *headerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    headerLabel.text = title;
    headerLabel.textColor = [SpotifyTheme secondaryText];
    headerLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    [headerContainer addSubview:headerLabel];
    [headerLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(headerContainer).offset(4.0);
        make.right.top.bottom.equalTo(headerContainer);
    }];
    [sectionStack addArrangedSubview:headerContainer];
    [headerContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(18.0);
    }];

    UIView *cardView = [[UIView alloc] initWithFrame:CGRectZero];
    cardView.backgroundColor = [SpotifyTheme surface];
    cardView.layer.cornerRadius = 12.0;
    cardView.clipsToBounds = YES;

    UIStackView *rowsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    rowsStack.axis = UILayoutConstraintAxisVertical;
    rowsStack.spacing = 0.0;
    [cardView addSubview:rowsStack];
    [rowsStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(cardView);
    }];

    [items enumerateObjectsUsingBlock:^(SpotifyProfileMenuItem *item,
                                        NSUInteger index,
                                        BOOL *stop) {
        SpotifyProfileMenuRowView *row =
            [[SpotifyProfileMenuRowView alloc] initWithItem:item];
        [row addTarget:self
                action:@selector(menuRowTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [rowsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(48.0);
        }];
        if (index + 1 < items.count) {
            [rowsStack addArrangedSubview:[self makeSeparatorRowWithLeadingInset:46.0]];
        }
    }];

    [sectionStack addArrangedSubview:cardView];
    [stack addArrangedSubview:sectionStack];
}

- (UIView *)makeSeparatorRowWithLeadingInset:(CGFloat)inset {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    UIView *line = [[UIView alloc] initWithFrame:CGRectZero];
    line.backgroundColor = [SpotifyTheme separator];
    [container addSubview:line];
    [line mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(container).offset(inset);
        make.right.top.bottom.equalTo(container);
    }];
    [container mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(0.5);
    }];
    return container;
}

- (UIView *)makeFooterWithGuestMode:(BOOL)isGuest {
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14.0;

    UIView *cardView = [[UIView alloc] initWithFrame:CGRectZero];
    cardView.backgroundColor = [SpotifyTheme surface];
    cardView.layer.cornerRadius = 12.0;
    cardView.clipsToBounds = YES;

    UIStackView *rowsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    rowsStack.axis = UILayoutConstraintAxisVertical;
    rowsStack.spacing = 0.0;
    [cardView addSubview:rowsStack];
    [rowsStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(cardView);
    }];

    SpotifyProfileMenuRowView *switchRow = [[SpotifyProfileMenuRowView alloc]
        initWithItem:[SpotifyProfileMenuItem
            itemWithTitle:isGuest ? @"登录或注册账号" : @"切换账号"
                 subtitle:nil
                   symbol:@"arrow.left.arrow.right"
                    badge:nil
              destructive:NO]];
    [switchRow addTarget:self
                  action:@selector(switchAccountTapped:)
        forControlEvents:UIControlEventTouchUpInside];

    SpotifyProfileMenuRowView *logoutRow = [[SpotifyProfileMenuRowView alloc]
        initWithItem:[SpotifyProfileMenuItem
            itemWithTitle:isGuest ? @"退出游客模式" : @"退出登录"
                 subtitle:nil
                   symbol:@"rectangle.portrait.and.arrow.right"
                    badge:nil
              destructive:YES]];
    [logoutRow addTarget:self
                  action:@selector(logoutTapped:)
        forControlEvents:UIControlEventTouchUpInside];

    [rowsStack addArrangedSubview:switchRow];
    [rowsStack addArrangedSubview:[self makeSeparatorRowWithLeadingInset:46.0]];
    [rowsStack addArrangedSubview:logoutRow];
    [switchRow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(48.0);
    }];
    [logoutRow mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(48.0);
    }];

    [stack addArrangedSubview:cardView];

    UILabel *versionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    versionLabel.text = @"Spotify Local · 1.0";
    versionLabel.textColor = [SpotifyTheme tertiaryText];
    versionLabel.font = [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightRegular];
    versionLabel.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:versionLabel];
    [versionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(18.0);
    }];
    return stack;
}

- (void)playEntranceAnimation {
}

- (void)updateAvatarWithDisplayName:(nullable NSString *)displayName
                        avatarImage:(nullable UIImage *)avatarImage
                    avatarURLString:(nullable NSString *)avatarURLString {
    [self.accountCard updateDisplayName:displayName ?: @"我"
                            avatarImage:avatarImage
                        avatarURLString:avatarURLString];
}

- (void)closeTapped:(id)sender {
    if (self.closeBlock) self.closeBlock();
}

- (void)menuRowTapped:(SpotifyProfileMenuRowView *)sender {
    if (self.actionBlock) self.actionBlock(sender.itemTitle);
}

- (void)switchAccountTapped:(id)sender {
    if (self.switchAccountBlock) self.switchAccountBlock();
}

- (void)logoutTapped:(id)sender {
    if (self.logoutBlock) self.logoutBlock();
}

@end
