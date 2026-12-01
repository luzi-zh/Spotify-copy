//
//  SpotifyAccountSettingsViewController.m
//  Spotify
//

#import "SpotifyAccountSettingsViewController.h"
#import "SpotifyAccountPreferencesStore.h"
#import "SpotifyAccountSettingItem.h"
#import "SpotifyAccountSettingSection.h"
#import "SpotifyAccountSettingsView.h"
#import "SpotifyAvatarPicker.h"
#import "SpotifySessionManager.h"
#import "SpotifyTheme.h"

@interface SpotifyAccountSettingsViewController ()

@property (nonatomic, assign) SpotifyAccountSettingsPage page;
@property (nonatomic, strong) SpotifyAccountSettingsView *contentView;
@property (nonatomic, strong, nullable) SpotifyAvatarPicker *avatarPicker;

@end

@implementation SpotifyAccountSettingsViewController

- (instancetype)initWithPage:(SpotifyAccountSettingsPage)page {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _page = page;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.contentView =
        [[SpotifyAccountSettingsView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self bindActions];
    [self observeChanges];
    [self reloadContent];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.backBlock = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    self.contentView.avatarTappedBlock = ^{
        [weakSelf presentAvatarPicker];
    };
    self.contentView.itemSelectedBlock =
        ^(SpotifyAccountSettingItem *item) {
        [weakSelf handleSelectedItem:item];
    };
    self.contentView.itemToggledBlock =
        ^(SpotifyAccountSettingItem *item, BOOL on) {
        [weakSelf handleToggledItem:item on:on];
    };
}

- (void)observeChanges {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(preferencesDidChange:)
                   name:SpotifyAccountPreferencesDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(sessionDidChange:)
                   name:SpotifySessionDidChangeNotification
                 object:nil];
}

- (void)preferencesDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadContent];
    });
}

- (void)sessionDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadContent];
    });
}

- (void)reloadContent {
    NSString *title = @"";
    NSString *subtitle = @"";
    NSArray<SpotifyAccountSettingSection *> *sections = @[];
    switch (self.page) {
        case SpotifyAccountSettingsPageProfile:
            title = @"个人资料";
            subtitle = @"管理昵称、个人简介和公开资料";
            sections = [self profileSections];
            break;
        case SpotifyAccountSettingsPageSecurity:
            title = @"账号与安全";
            subtitle = @"检查登录方式、密码和已登录设备";
            sections = [self securitySections];
            break;
        case SpotifyAccountSettingsPageNotifications:
            title = @"通知与消息";
            subtitle = @"选择想接收的音乐、播客和社交动态";
            sections = [self notificationSections];
            break;
        case SpotifyAccountSettingsPageAppearance:
            title = @"外观与语言";
            subtitle = @"调整显示风格和账户页面的显示语言";
            sections = [self appearanceSections];
            break;
        case SpotifyAccountSettingsPageStorage:
            title = @"存储与下载";
            subtitle = @"管理缓存、离线下载和音质偏好";
            sections = [self storageSections];
            break;
    }
    [self.contentView configureWithTitle:title
                               subtitle:subtitle
                               sections:sections];
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    [self.contentView
        configureProfileAvatarWithDisplayName:session.displayName
                                  avatarImage:session.customAvatarImage
                              avatarURLString:session.avatarURLString
                                      visible:(self.page == SpotifyAccountSettingsPageProfile)];
    [self.contentView refreshAppearance];
}

- (NSArray<SpotifyAccountSettingSection *> *)profileSections {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    NSString *account = session.isGuest
        ? @"游客账号"
        : (session.account.length > 0 ? session.account : @"本地账号");
    NSString *bio = preferences.profileBio;
    NSString *bioValue = bio.length > 0 ? @"已填写" : @"未填写";
    NSString *avatarValue = session.customAvatarImage != nil ? @"已设置" : @"默认";

    return @[
        [SpotifyAccountSettingSection sectionWithTitle:@"公开资料"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierAvatar
                                title:@"头像"
                             subtitle:@"从相册选择或拍照设置头像"
                               symbol:@"person.crop.circle"
                                value:avatarValue],
                [self disclosureItem:SpotifyAccountSettingIdentifierNickname
                                title:@"昵称"
                             subtitle:@"显示在个人主页和好友动态中"
                               symbol:@"person.fill"
                                value:session.displayName],
                [self disclosureItem:SpotifyAccountSettingIdentifierBio
                                title:@"个人简介"
                             subtitle:@"用一句话介绍你的音乐品味"
                               symbol:@"text.quote"
                                value:bioValue],
                [self toggleItem:SpotifyAccountSettingIdentifierPublicProfile
                            title:@"公开个人资料"
                         subtitle:@"允许其他用户查看你的主页"
                           symbol:@"person.crop.circle.badge.checkmark"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferencePublicProfile]]
            ]],
        [SpotifyAccountSettingSection sectionWithTitle:@"账户信息"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierAccount
                                title:@"登录账号"
                             subtitle:session.isGuest
                                 ? @"登录正式账号后可同步收藏"
                                 : @"用于登录和保护账户"
                               symbol:@"envelope.fill"
                                value:account]
            ]]
    ];
}

- (NSArray<SpotifyAccountSettingSection *> *)securitySections {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    NSString *passwordValue = session.isGuest ? @"游客模式" : @"已设置";
    NSString *account = session.isGuest
        ? @"游客账号"
        : (session.account.length > 0 ? session.account : @"本地账号");

    return @[
        [SpotifyAccountSettingSection sectionWithTitle:@"账户"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierAccount
                                title:@"登录账号"
                             subtitle:@"当前设备上的登录身份"
                               symbol:@"person.crop.circle"
                                value:account]
            ]],
        [SpotifyAccountSettingSection sectionWithTitle:@"登录保护"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierPassword
                                title:@"密码"
                             subtitle:@"定期更新密码可以提升安全性"
                               symbol:@"key.fill"
                                value:passwordValue],
                [self toggleItem:SpotifyAccountSettingIdentifierTwoFactor
                            title:@"双重验证"
                         subtitle:@"登录新设备时需要额外验证"
                           symbol:@"lock.shield.fill"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceTwoFactorAuthentication]]
            ]],
        [SpotifyAccountSettingSection sectionWithTitle:@"设备与登录"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierDevices
                                title:@"已登录设备"
                             subtitle:@"查看并管理当前登录会话"
                               symbol:@"iphone.gen3"
                                value:@"1 台设备"]
            ]]
    ];
}

- (NSArray<SpotifyAccountSettingSection *> *)notificationSections {
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    return @[
        [SpotifyAccountSettingSection sectionWithTitle:@"应用通知"
            items:@[
                [self toggleItem:SpotifyAccountSettingIdentifierNewReleaseNotifications
                            title:@"新歌与专辑"
                         subtitle:@"关注艺人发布新作品时提醒"
                           symbol:@"music.note"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceNewReleaseNotifications]],
                [self toggleItem:SpotifyAccountSettingIdentifierPodcastNotifications
                            title:@"播客更新"
                         subtitle:@"订阅节目发布新单集时提醒"
                           symbol:@"mic.fill"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferencePodcastNotifications]],
                [self toggleItem:SpotifyAccountSettingIdentifierSocialNotifications
                            title:@"消息与社交动态"
                         subtitle:@"好友分享和共同歌单动态"
                           symbol:@"message.fill"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceSocialNotifications]]
            ]],
        [SpotifyAccountSettingSection sectionWithTitle:@"其他通知"
            items:@[
                [self toggleItem:SpotifyAccountSettingIdentifierEmailNotifications
                            title:@"电子邮件"
                         subtitle:@"接收账户活动和精选推荐邮件"
                           symbol:@"envelope.badge.fill"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceEmailNotifications]]
            ]]
    ];
}

- (NSArray<SpotifyAccountSettingSection *> *)appearanceSections {
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    NSInteger appearance =
        [preferences integerForPreference:
            SpotifyAccountPreferenceAppearanceMode];
    NSInteger language =
        [preferences integerForPreference:
            SpotifyAccountPreferenceLanguageMode];
    return @[
        [SpotifyAccountSettingSection sectionWithTitle:@"显示"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierAppearance
                                title:@"外观模式"
                             subtitle:@"在深色与白色外观之间切换"
                               symbol:@"circle.lefthalf.filled"
                                value:[self appearanceTitle:appearance]],
                [self disclosureItem:SpotifyAccountSettingIdentifierLanguage
                                title:@"显示语言"
                             subtitle:@"保存账户页面使用的语言"
                               symbol:@"globe"
                                value:[self languageTitle:language]]
            ]]
    ];
}

- (NSArray<SpotifyAccountSettingSection *> *)storageSections {
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    NSInteger quality =
        [preferences integerForPreference:
            SpotifyAccountPreferenceDownloadQuality];
    return @[
        [SpotifyAccountSettingSection sectionWithTitle:@"存储空间"
            items:@[
                [self disclosureItem:SpotifyAccountSettingIdentifierCache
                                title:@"缓存与临时文件"
                             subtitle:@"清理后不会删除已保存的离线内容"
                               symbol:@"externaldrive.fill"
                                value:[self cacheTitle:preferences.cacheSizeMB]]
            ]],
        [SpotifyAccountSettingSection sectionWithTitle:@"下载"
            items:@[
                [self toggleItem:SpotifyAccountSettingIdentifierWiFiDownloads
                            title:@"仅在 Wi-Fi 下载"
                         subtitle:@"避免使用移动网络下载音乐"
                           symbol:@"wifi"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceWiFiDownloads]],
                [self toggleItem:SpotifyAccountSettingIdentifierCellularDownloads
                            title:@"允许移动网络下载"
                         subtitle:@"使用蜂窝数据保存离线内容"
                           symbol:@"antenna.radiowaves.left.and.right"
                               on:[preferences boolForPreference:
                                   SpotifyAccountPreferenceCellularDownloads]],
                [self disclosureItem:SpotifyAccountSettingIdentifierDownloadQuality
                                title:@"下载音质"
                             subtitle:@"音质越高占用的空间越大"
                               symbol:@"waveform.badge.magnifyingglass"
                                value:[self qualityTitle:quality]]
            ]]
    ];
}

- (SpotifyAccountSettingItem *)disclosureItem:
    (SpotifyAccountSettingIdentifier)identifier
                                          title:(NSString *)title
                                       subtitle:(NSString *)subtitle
                                         symbol:(NSString *)symbol
                                          value:(NSString *)value {
    return [SpotifyAccountSettingItem itemWithIdentifier:identifier
                                                   title:title
                                                subtitle:subtitle
                                                  symbol:symbol
                                                 rowType:
        SpotifyAccountSettingRowTypeDisclosure
                                                   value:value
                                                      on:NO];
}

- (SpotifyAccountSettingItem *)toggleItem:
    (SpotifyAccountSettingIdentifier)identifier
                                      title:(NSString *)title
                                   subtitle:(NSString *)subtitle
                                     symbol:(NSString *)symbol
                                         on:(BOOL)on {
    return [SpotifyAccountSettingItem itemWithIdentifier:identifier
                                                   title:title
                                                subtitle:subtitle
                                                  symbol:symbol
                                                 rowType:
        SpotifyAccountSettingRowTypeToggle
                                                   value:nil
                                                      on:on];
}

- (void)handleSelectedItem:(SpotifyAccountSettingItem *)item {
    switch (item.identifier) {
        case SpotifyAccountSettingIdentifierAvatar:
            [self presentAvatarPicker];
            break;
        case SpotifyAccountSettingIdentifierNickname:
            [self presentNicknameEditor];
            break;
        case SpotifyAccountSettingIdentifierBio:
            [self presentBioEditor];
            break;
        case SpotifyAccountSettingIdentifierAccount:
            [self presentAccountDetails];
            break;
        case SpotifyAccountSettingIdentifierPassword:
            [self presentPasswordActions];
            break;
        case SpotifyAccountSettingIdentifierDevices:
            [self presentDeviceActions];
            break;
        case SpotifyAccountSettingIdentifierAppearance:
            [self presentAppearanceOptions];
            break;
        case SpotifyAccountSettingIdentifierLanguage:
            [self presentLanguageOptions];
            break;
        case SpotifyAccountSettingIdentifierCache:
            [self confirmClearCache];
            break;
        case SpotifyAccountSettingIdentifierDownloadQuality:
            [self presentDownloadQualityOptions];
            break;
        default:
            break;
    }
}

- (void)handleToggledItem:(SpotifyAccountSettingItem *)item on:(BOOL)on {
    SpotifyAccountPreference preference;
    switch (item.identifier) {
        case SpotifyAccountSettingIdentifierPublicProfile:
            preference = SpotifyAccountPreferencePublicProfile;
            break;
        case SpotifyAccountSettingIdentifierTwoFactor:
            preference =
                SpotifyAccountPreferenceTwoFactorAuthentication;
            break;
        case SpotifyAccountSettingIdentifierNewReleaseNotifications:
            preference =
                SpotifyAccountPreferenceNewReleaseNotifications;
            break;
        case SpotifyAccountSettingIdentifierPodcastNotifications:
            preference =
                SpotifyAccountPreferencePodcastNotifications;
            break;
        case SpotifyAccountSettingIdentifierSocialNotifications:
            preference =
                SpotifyAccountPreferenceSocialNotifications;
            break;
        case SpotifyAccountSettingIdentifierEmailNotifications:
            preference =
                SpotifyAccountPreferenceEmailNotifications;
            break;
        case SpotifyAccountSettingIdentifierWiFiDownloads:
            preference =
                SpotifyAccountPreferenceWiFiDownloads;
            break;
        case SpotifyAccountSettingIdentifierCellularDownloads:
            preference =
                SpotifyAccountPreferenceCellularDownloads;
            break;
        default:
            return;
    }
    [[SpotifyAccountPreferencesStore sharedStore]
        setBool:on
        forPreference:preference];
    UISelectionFeedbackGenerator *feedback =
        [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
}

- (void)presentAvatarPicker {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    self.avatarPicker = [[SpotifyAvatarPicker alloc] init];
    __weak typeof(self) weakSelf = self;
    [self.avatarPicker presentFromViewController:self
                                 hasCustomAvatar:(session.customAvatarImage != nil)
                                      completion:^(UIImage *selectedImage, BOOL didRemove) {
        weakSelf.avatarPicker = nil;
        if (didRemove) {
            [session updateAvatarImage:nil];
            [weakSelf.contentView showMessage:@"已恢复默认头像"];
            [weakSelf reloadContent];
        } else if (selectedImage != nil) {
            [session updateAvatarImage:selectedImage];
            [weakSelf.contentView showMessage:@"头像已更新"];
            [weakSelf reloadContent];
        }
    }];
}

- (void)presentNicknameEditor {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"修改昵称"
                                           message:@"这个名称会显示在个人主页"
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.text = session.displayName;
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.autocapitalizationType = UITextAutocapitalizationTypeWords;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text;
        NSString *trimmed = [name
            stringByTrimmingCharactersInSet:
                [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length == 0) {
            [weakSelf.contentView showMessage:@"昵称不能为空"];
            return;
        }
        [session updateDisplayName:name];
        [weakSelf.contentView showMessage:@"昵称已更新"];
        [weakSelf reloadContent];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)presentBioEditor {
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"个人简介"
                                           message:@"写一句介绍自己的话"
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.text = preferences.profileBio;
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"保存"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [preferences setProfileBio:alert.textFields.firstObject.text];
        [weakSelf.contentView showMessage:@"个人简介已保存"];
        [weakSelf reloadContent];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)presentAccountDetails {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    NSString *message =
        [NSString stringWithFormat:@"账号：%@\n类型：%@",
         session.account ?: @"游客账号",
         session.isGuest ? @"游客" : @"会员账户"];
    [self showInfoWithTitle:@"账户信息" message:message];
}

- (void)presentPasswordActions {
    if ([SpotifySessionManager sharedManager].isGuest) {
        [self showInfoWithTitle:@"游客模式"
                        message:@"登录正式账号后即可设置密码和双重验证。"];
        return;
    }
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"密码"
                                           message:@"本演示不会发送真实邮件"
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"发送重置密码邮件"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [weakSelf showInfoWithTitle:@"重置邮件"
                            message:@"重置密码邮件已发送到当前账号。"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMidY(self.view.bounds),
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentDeviceActions {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"已登录设备"
                                           message:@"当前设备：此 iPhone"
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"移除其他设备"
                                             style:UIAlertActionStyleDestructive
                                           handler:^(UIAlertAction *action) {
        [self showInfoWithTitle:@"设备已更新"
                        message:@"其他设备的登录会话已移除。"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMidY(self.view.bounds),
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentAppearanceOptions {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"外观模式"
                                           message:nil
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"深色"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [weakSelf setAppearanceMode:SpotifyAccountAppearanceModeDark];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"白色"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [weakSelf setAppearanceMode:SpotifyAccountAppearanceModeLight];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMidY(self.view.bounds),
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)setAppearanceMode:(SpotifyAccountAppearanceMode)mode {
    [SpotifyTheme setAppearanceMode:
        mode == SpotifyAccountAppearanceModeLight
            ? SpotifyAppearanceModeLight
            : SpotifyAppearanceModeDark];
    [[SpotifyAccountPreferencesStore sharedStore]
        setInteger:mode
        forPreference:SpotifyAccountPreferenceAppearanceMode];
    [self setNeedsStatusBarAppearanceUpdate];
    [self.contentView showMessage:
        mode == SpotifyAccountAppearanceModeLight
            ? @"已切换为白色外观"
            : @"已切换为深色外观"];
}

- (void)presentLanguageOptions {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"显示语言"
                                           message:@"语言偏好会保存在本机"
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray<NSString *> *titles =
        @[@"简体中文", @"繁體中文", @"English"];
    __weak typeof(self) weakSelf = self;
    for (NSInteger index = 0; index < titles.count; index++) {
        NSString *title = titles[index];
        [sheet addAction:[UIAlertAction actionWithTitle:title
                                                 style:UIAlertActionStyleDefault
                                               handler:^(UIAlertAction *action) {
            [[SpotifyAccountPreferencesStore sharedStore]
                setInteger:index
                forPreference:SpotifyAccountPreferenceLanguageMode];
            [weakSelf.contentView showMessage:
                [NSString stringWithFormat:@"语言已设置为 %@", title]];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMidY(self.view.bounds),
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)confirmClearCache {
    SpotifyAccountPreferencesStore *preferences =
        [SpotifyAccountPreferencesStore sharedStore];
    NSString *message =
        [NSString stringWithFormat:@"将清理 %@ 的缓存，不会删除歌单。",
         [self cacheTitle:preferences.cacheSizeMB]];
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"清理缓存"
                                           message:message
                                    preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"清理"
                                             style:UIAlertActionStyleDestructive
                                           handler:^(UIAlertAction *action) {
        [preferences clearCache];
        [weakSelf.contentView showMessage:@"缓存已清理"];
        [weakSelf reloadContent];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)presentDownloadQualityOptions {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"下载音质"
                                           message:@"音质越高占用空间越大"
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray<NSString *> *titles =
        @[@"自动", @"高品质", @"非常高"];
    __weak typeof(self) weakSelf = self;
    for (NSInteger index = 0; index < titles.count; index++) {
        NSString *title = titles[index];
        [sheet addAction:[UIAlertAction actionWithTitle:title
                                                 style:UIAlertActionStyleDefault
                                               handler:^(UIAlertAction *action) {
            [[SpotifyAccountPreferencesStore sharedStore]
                setInteger:index
                forPreference:SpotifyAccountPreferenceDownloadQuality];
            [weakSelf.contentView showMessage:
                [NSString stringWithFormat:@"下载音质：%@", title]];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMidY(self.view.bounds),
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showInfoWithTitle:(NSString *)title message:(NSString *)message {
    if (self.presentedViewController) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [self showInfoWithTitle:title message:message];
        });
        return;
    }
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                           message:message
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好"
                                             style:UIAlertActionStyleDefault
                                           handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (NSString *)appearanceTitle:(NSInteger)mode {
    return mode == SpotifyAccountAppearanceModeLight
        ? @"白色" : @"深色";
}

- (NSString *)languageTitle:(NSInteger)mode {
    switch (mode) {
        case SpotifyAccountLanguageModeTraditionalChinese:
            return @"繁體中文";
        case SpotifyAccountLanguageModeEnglish:
            return @"English";
        default:
            return @"简体中文";
    }
}

- (NSString *)qualityTitle:(NSInteger)quality {
    switch (quality) {
        case SpotifyAccountDownloadQualityHigh:
            return @"高品质";
        case SpotifyAccountDownloadQualityVeryHigh:
            return @"非常高";
        default:
            return @"自动";
    }
}

- (NSString *)cacheTitle:(double)cacheSizeMB {
    if (cacheSizeMB <= 0.01) {
        return @"0 MB";
    }
    return [NSString stringWithFormat:@"%.1f MB", cacheSizeMB];
}

@end
