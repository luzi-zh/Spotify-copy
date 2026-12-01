//
//  SpotifyAccountSettingsView.m
//  Spotify
//

#import "SpotifyAccountSettingsView.h"
#import "SpotifyAccountSettingRowView.h"
#import "SpotifyAccountSettingsHeaderView.h"
#import "SpotifyAvatarView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountSettingsView ()

@property (nonatomic, strong) SpotifyAccountSettingsHeaderView *headerView;
@property (nonatomic, strong) UIView *profileAvatarContainer;
@property (nonatomic, strong) SpotifyAvatarView *profileAvatarView;
@property (nonatomic, strong) UIStackView *sectionsStack;
@property (nonatomic, strong, nullable) UILabel *toastLabel;

@end

@implementation SpotifyAccountSettingsView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildInterface];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    _headerView =
        [[SpotifyAccountSettingsHeaderView alloc] initWithTitle:@""
                                                       subtitle:@""];
    __weak typeof(self) weakSelf = self;
    _headerView.backBlock = ^{
        if (weakSelf.backBlock) weakSelf.backBlock();
    };
    [self addSubview:_headerView];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    [self addSubview:scrollView];

    _sectionsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _sectionsStack.axis = UILayoutConstraintAxisVertical;
    _sectionsStack.spacing = 22.0;
    [scrollView addSubview:_sectionsStack];

    [self buildProfileAvatarContainer];

    [_headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.mas_safeAreaLayoutGuideTop).offset(4.0);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.height.mas_equalTo(84.0);
    }];
    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_headerView.mas_bottom).offset(12.0);
        make.left.right.bottom.equalTo(self);
    }];
    _sectionsStack.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *contentGuide = scrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_sectionsStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor],
        [_sectionsStack.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor
                                                     constant:18.0],
        [_sectionsStack.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor
                                                      constant:-18.0],
        [_sectionsStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor
                                                    constant:-28.0]
    ]];
}

- (void)buildProfileAvatarContainer {
    _profileAvatarContainer = [[UIView alloc] initWithFrame:CGRectZero];

    UIControl *avatarButton = [[UIControl alloc] initWithFrame:CGRectZero];
    avatarButton.isAccessibilityElement = YES;
    avatarButton.accessibilityTraits = UIAccessibilityTraitButton;
    avatarButton.accessibilityLabel = @"更换头像";
    [avatarButton addTarget:self
                     action:@selector(avatarTapped:)
           forControlEvents:UIControlEventTouchUpInside];
    [_profileAvatarContainer addSubview:avatarButton];

    _profileAvatarView = [[SpotifyAvatarView alloc] initWithFrame:CGRectZero];
    _profileAvatarView.showsEditBadge = YES;
    [avatarButton addSubview:_profileAvatarView];

    UIButton *changeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [changeButton setTitle:@"更换头像" forState:UIControlStateNormal];
    [changeButton setTitleColor:[SpotifyTheme primaryText]
                       forState:UIControlStateNormal];
    changeButton.titleLabel.font =
        [SpotifyTheme fontOfSize:13.5 weight:UIFontWeightSemibold];
    [changeButton addTarget:self
                     action:@selector(avatarTapped:)
           forControlEvents:UIControlEventTouchUpInside];
    [_profileAvatarContainer addSubview:changeButton];

    [avatarButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_profileAvatarContainer).offset(4.0);
        make.centerX.equalTo(_profileAvatarContainer);
        make.width.height.mas_equalTo(76.0);
    }];
    [_profileAvatarView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(avatarButton);
    }];
    [changeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(avatarButton.mas_bottom).offset(8.0);
        make.centerX.equalTo(_profileAvatarContainer);
        make.height.mas_equalTo(28.0);
        make.bottom.equalTo(_profileAvatarContainer);
    }];
}

- (void)configureProfileAvatarWithDisplayName:(nullable NSString *)displayName
                                  avatarImage:(nullable UIImage *)avatarImage
                              avatarURLString:(nullable NSString *)avatarURLString
                                      visible:(BOOL)visible {
    if (!visible) {
        if (self.profileAvatarContainer.superview == self.sectionsStack) {
            [self.sectionsStack removeArrangedSubview:self.profileAvatarContainer];
            [self.profileAvatarContainer removeFromSuperview];
        }
        return;
    }
    [self.profileAvatarView configureWithDisplayName:displayName
                                         avatarImage:avatarImage
                                     avatarURLString:avatarURLString];
    if (self.profileAvatarContainer.superview != self.sectionsStack) {
        [self.sectionsStack insertArrangedSubview:self.profileAvatarContainer
                                          atIndex:0];
    }
}

- (void)configureWithTitle:(NSString *)title
                  subtitle:(NSString *)subtitle
                  sections:(NSArray<SpotifyAccountSettingSection *> *)sections {
    [self.headerView updateWithTitle:title subtitle:subtitle];

    for (UIView *view in self.sectionsStack.arrangedSubviews.copy) {
        [self.sectionsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    __weak typeof(self) weakSelf = self;
    for (SpotifyAccountSettingSection *section in sections) {
        UIStackView *sectionStack = [[UIStackView alloc] initWithFrame:CGRectZero];
        sectionStack.axis = UILayoutConstraintAxisVertical;
        sectionStack.spacing = 6.0;

        UIView *headerContainer = [[UIView alloc] initWithFrame:CGRectZero];
        UILabel *headerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        headerLabel.text = section.title;
        headerLabel.textColor = [SpotifyTheme secondaryText];
        headerLabel.font =
            [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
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

        [section.items enumerateObjectsUsingBlock:^(SpotifyAccountSettingItem *item,
                                                    NSUInteger index,
                                                    BOOL *stop) {
            SpotifyAccountSettingRowView *row =
                [[SpotifyAccountSettingRowView alloc] initWithItem:item];
            row.selectionBlock = ^(SpotifyAccountSettingItem *selectedItem) {
                if (weakSelf.itemSelectedBlock) {
                    weakSelf.itemSelectedBlock(selectedItem);
                }
            };
            row.toggleBlock =
                ^(SpotifyAccountSettingItem *toggledItem, BOOL on) {
                if (weakSelf.itemToggledBlock) {
                    weakSelf.itemToggledBlock(toggledItem, on);
                }
            };
            [rowsStack addArrangedSubview:row];
            [row mas_makeConstraints:^(MASConstraintMaker *make) {
                make.height.mas_equalTo(58.0);
            }];
            if (index + 1 < section.items.count) {
                [rowsStack addArrangedSubview:[self makeSeparatorRowWithLeadingInset:46.0]];
            }
        }];
        [sectionStack addArrangedSubview:cardView];
        [self.sectionsStack addArrangedSubview:sectionStack];
    }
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

- (void)refreshAppearance {
    self.backgroundColor = [SpotifyTheme background];
}

- (void)avatarTapped:(id)sender {
    if (self.avatarTappedBlock) {
        self.avatarTappedBlock();
    }
}

- (void)showMessage:(NSString *)message {
    [self.toastLabel removeFromSuperview];
    UILabel *toast = [[UILabel alloc] initWithFrame:CGRectZero];
    toast.backgroundColor = [SpotifyTheme elevatedSurface];
    toast.textColor = [SpotifyTheme primaryText];
    toast.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.layer.cornerRadius = 17.0;
    toast.layer.borderWidth = 0.5;
    toast.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
    toast.clipsToBounds = YES;
    toast.text = message;
    [self addSubview:toast];
    self.toastLabel = toast;
    [toast mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.bottom.equalTo(self.mas_safeAreaLayoutGuideBottom).offset(-22.0);
        make.height.mas_equalTo(34.0);
        make.width.mas_greaterThanOrEqualTo(140.0);
        make.width.mas_lessThanOrEqualTo(self.mas_width).offset(-40.0);
    }];
    toast.alpha = 0.0;
    [UIView animateWithDuration:0.18 animations:^{
        toast.alpha = 1.0;
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.7 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.2 animations:^{
            toast.alpha = 0.0;
        } completion:^(BOOL finished) {
            [toast removeFromSuperview];
        }];
    });
}

@end
