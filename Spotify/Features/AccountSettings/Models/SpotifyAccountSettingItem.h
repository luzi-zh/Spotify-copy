//
//  SpotifyAccountSettingItem.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAccountSettingIdentifier) {
    SpotifyAccountSettingIdentifierAvatar = 0,
    SpotifyAccountSettingIdentifierNickname,
    SpotifyAccountSettingIdentifierAccount,
    SpotifyAccountSettingIdentifierBio,
    SpotifyAccountSettingIdentifierPublicProfile,
    SpotifyAccountSettingIdentifierPassword,
    SpotifyAccountSettingIdentifierTwoFactor,
    SpotifyAccountSettingIdentifierDevices,
    SpotifyAccountSettingIdentifierNewReleaseNotifications,
    SpotifyAccountSettingIdentifierPodcastNotifications,
    SpotifyAccountSettingIdentifierSocialNotifications,
    SpotifyAccountSettingIdentifierEmailNotifications,
    SpotifyAccountSettingIdentifierAppearance,
    SpotifyAccountSettingIdentifierLanguage,
    SpotifyAccountSettingIdentifierCache,
    SpotifyAccountSettingIdentifierWiFiDownloads,
    SpotifyAccountSettingIdentifierCellularDownloads,
    SpotifyAccountSettingIdentifierDownloadQuality
};

typedef NS_ENUM(NSInteger, SpotifyAccountSettingRowType) {
    SpotifyAccountSettingRowTypeDisclosure = 0,
    SpotifyAccountSettingRowTypeToggle = 1
};

@interface SpotifyAccountSettingItem : NSObject

@property (nonatomic, assign, readonly) SpotifyAccountSettingIdentifier identifier;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly, nullable) NSString *subtitle;
@property (nonatomic, copy, readonly) NSString *symbol;
@property (nonatomic, assign, readonly) SpotifyAccountSettingRowType rowType;
@property (nonatomic, copy, readonly, nullable) NSString *value;
@property (nonatomic, assign, readonly, getter=isOn) BOOL on;

+ (instancetype)itemWithIdentifier:(SpotifyAccountSettingIdentifier)identifier
                             title:(NSString *)title
                          subtitle:(nullable NSString *)subtitle
                            symbol:(NSString *)symbol
                           rowType:(SpotifyAccountSettingRowType)rowType
                             value:(nullable NSString *)value
                                on:(BOOL)on;

@end

NS_ASSUME_NONNULL_END
