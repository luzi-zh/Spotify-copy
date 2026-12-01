//
//  SpotifyHomeHeaderView.m
//  Spotify
//

#import "SpotifyHomeHeaderView.h"
#import "SpotifyAvatarView.h"
#import "SpotifyLogoView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyHomeHeaderView ()

@property (nonatomic, strong) UILabel *greetingLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIButton *profileButton;
@property (nonatomic, strong) SpotifyAvatarView *avatarView;

@end

@implementation SpotifyHomeHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
        [self updateGreeting];
    }
    return self;
}

- (void)buildView {
    SpotifyLogoView *logoView = [[SpotifyLogoView alloc] initWithFrame:CGRectZero];
    [self addSubview:logoView];

    UILabel *brandLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    brandLabel.text = @"Spotify";
    brandLabel.textColor = [SpotifyTheme primaryText];
    brandLabel.font = [SpotifyTheme fontOfSize:18.0 weight:UIFontWeightBold];
    [self addSubview:brandLabel];

    _profileButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _profileButton.backgroundColor = UIColor.clearColor;
    _profileButton.layer.cornerRadius = 17.0;
    _profileButton.accessibilityLabel = @"打开个人资料抽屉";
    [_profileButton addTarget:self
                       action:@selector(profileTapped:)
             forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_profileButton];

    _avatarView = [[SpotifyAvatarView alloc] initWithFrame:CGRectZero];
    [_profileButton addSubview:_avatarView];
    [_avatarView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(_profileButton);
    }];

    _greetingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _greetingLabel.textColor = [SpotifyTheme primaryText];
    _greetingLabel.font = [SpotifyTheme fontOfSize:26.0 weight:UIFontWeightBold];
    [self addSubview:_greetingLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.text = @"游客模式";
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightMedium];
    _subtitleLabel.hidden = YES;
    [self addSubview:_subtitleLabel];

    [logoView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self);
        make.top.equalTo(self).offset(2.0);
        make.width.height.mas_equalTo(24.0);
    }];
    [brandLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(logoView.mas_right).offset(7.0);
        make.centerY.equalTo(logoView);
    }];
    [_profileButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self);
        make.centerY.equalTo(logoView);
        make.width.height.mas_equalTo(34.0);
    }];
    [_greetingLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self);
        make.top.equalTo(logoView.mas_bottom).offset(10.0);
        make.height.mas_equalTo(32.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_greetingLabel.mas_right).offset(8.0);
        make.centerY.equalTo(_greetingLabel).offset(1.0);
        make.right.lessThanOrEqualTo(self);
    }];
}

- (void)updateDisplayName:(NSString *)displayName isGuest:(BOOL)isGuest {
    [self updateDisplayName:displayName
                    isGuest:isGuest
                avatarImage:nil
            avatarURLString:nil];
}

- (void)updateDisplayName:(NSString *)displayName
                  isGuest:(BOOL)isGuest
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString {
    NSString *fallbackName = displayName.length > 0
        ? displayName
        : (isGuest ? @"游" : @"我");
    [self.avatarView configureWithDisplayName:fallbackName
                                  avatarImage:avatarImage
                              avatarURLString:avatarURLString];
    self.profileButton.accessibilityLabel =
        [NSString stringWithFormat:@"打开个人资料抽屉，%@",
         isGuest ? @"游客账号" : fallbackName];
    self.subtitleLabel.hidden = !isGuest;
    self.subtitleLabel.text = isGuest ? @"游客模式" : nil;
}

- (void)updateGreeting {
    NSInteger hour = [[NSCalendar currentCalendar] component:NSCalendarUnitHour
                                                   fromDate:[NSDate date]];
    NSString *greeting = @"晚上好";
    if (hour < 12) {
        greeting = @"早上好";
    } else if (hour < 18) {
        greeting = @"下午好";
    }
    self.greetingLabel.text = greeting;
}

- (void)profileTapped:(UIButton *)sender {
    if (self.profileSelectedBlock) {
        self.profileSelectedBlock();
    }
}

@end
