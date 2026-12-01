//
//  SpotifyAuthRememberedAccountsView.m
//  Spotify
//

#import "SpotifyAuthRememberedAccountsView.h"
#import "SpotifyLocalAccount.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyRememberedAccountPillButton : UIControl

@property (nonatomic, strong) SpotifyLocalAccount *account;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL selectedAccount;

- (instancetype)initWithAccount:(SpotifyLocalAccount *)account
                       selected:(BOOL)selected;

@end

@implementation SpotifyRememberedAccountPillButton

- (instancetype)initWithAccount:(SpotifyLocalAccount *)account
                       selected:(BOOL)selected {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _account = account;
        _selectedAccount = selected;
        self.layer.cornerRadius = 19.0;
        self.layer.borderWidth = 1.0;
        self.backgroundColor = selected
            ? [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.14]
            : [SpotifyTheme subtleSurface];
        [self updateBorderColor];

        NSString *initial = account.nickname.length > 0
            ? [account.nickname substringToIndex:1].uppercaseString
            : @"我";

        _badgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _badgeLabel.text = initial;
        _badgeLabel.textAlignment = NSTextAlignmentCenter;
        _badgeLabel.font = [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightBold];
        _badgeLabel.textColor = selected ? UIColor.blackColor : [SpotifyTheme primaryText];
        _badgeLabel.backgroundColor = selected
            ? [SpotifyTheme brandGreen]
            : [SpotifyTheme elevatedSurface];
        _badgeLabel.layer.cornerRadius = 11.0;
        _badgeLabel.clipsToBounds = YES;
        _badgeLabel.userInteractionEnabled = NO;
        [self addSubview:_badgeLabel];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = [NSString stringWithFormat:@"%@ · %@",
                            account.nickname,
                            account.maskedPhone];
        _titleLabel.textColor = selected ? [SpotifyTheme primaryText] : [SpotifyTheme secondaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightSemibold];
        _titleLabel.userInteractionEnabled = NO;
        [self addSubview:_titleLabel];

        [_badgeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self).offset(8.0);
            make.centerY.equalTo(self);
            make.width.height.mas_equalTo(22.0);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_badgeLabel.mas_right).offset(7.0);
            make.right.equalTo(self).offset(-12.0);
            make.centerY.equalTo(self);
        }];
        [self mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(38.0);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        self.accessibilityLabel = _titleLabel.text;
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
    UIColor *color = self.selectedAccount
        ? [SpotifyTheme brandGreen]
        : [SpotifyTheme separator];
    self.layer.borderColor =
        [color resolvedColorWithTraitCollection:self.traitCollection].CGColor;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.72 : 1.0;
}

@end

@interface SpotifyAuthRememberedAccountsView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *pillsStack;
@property (nonatomic, assign, readwrite) BOOL hasAccounts;

@end

@implementation SpotifyAuthRememberedAccountsView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = @"已记住的本地账号";
    _titleLabel.textColor = [SpotifyTheme secondaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightMedium];
    [self addSubview:_titleLabel];

    _scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _scrollView.showsHorizontalScrollIndicator = NO;
    _scrollView.showsVerticalScrollIndicator = NO;
    _scrollView.alwaysBounceHorizontal = YES;
    [self addSubview:_scrollView];

    _pillsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _pillsStack.axis = UILayoutConstraintAxisHorizontal;
    _pillsStack.alignment = UIStackViewAlignmentCenter;
    _pillsStack.spacing = 8.0;
    [_scrollView addSubview:_pillsStack];

    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.right.equalTo(self);
        make.height.mas_equalTo(18.0);
    }];
    [_scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_titleLabel.mas_bottom).offset(10.0);
        make.left.right.equalTo(self);
        make.height.mas_equalTo(42.0);
        make.bottom.equalTo(self).offset(-4.0);
    }];
    [_pillsStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(_scrollView);
        make.height.equalTo(_scrollView);
    }];
}

- (void)configureWithAccounts:(NSArray<SpotifyLocalAccount *> *)accounts
                selectedPhone:(nullable NSString *)selectedPhone {
    for (UIView *subview in [self.pillsStack.arrangedSubviews copy]) {
        [self.pillsStack removeArrangedSubview:subview];
        [subview removeFromSuperview];
    }

    self.hasAccounts = accounts.count > 0;
    for (SpotifyLocalAccount *account in accounts) {
        BOOL selected = selectedPhone.length > 0 &&
            [account.phone isEqualToString:selectedPhone];
        SpotifyRememberedAccountPillButton *pill =
            [[SpotifyRememberedAccountPillButton alloc] initWithAccount:account
                                                               selected:selected];
        [pill addTarget:self
                 action:@selector(pillTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [self.pillsStack addArrangedSubview:pill];
    }
}

- (void)pillTapped:(SpotifyRememberedAccountPillButton *)sender {
    if (self.accountSelectedBlock && sender.account) {
        self.accountSelectedBlock(sender.account);
    }
}

@end
