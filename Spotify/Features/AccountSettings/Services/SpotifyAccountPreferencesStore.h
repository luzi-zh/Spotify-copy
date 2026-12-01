//
//  SpotifyAccountPreferencesStore.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const
    SpotifyAccountPreferencesDidChangeNotification;

typedef NS_ENUM(NSInteger, SpotifyAccountPreference) {
    SpotifyAccountPreferenceNewReleaseNotifications = 0,
    SpotifyAccountPreferencePodcastNotifications,
    SpotifyAccountPreferenceSocialNotifications,
    SpotifyAccountPreferenceEmailNotifications,
    SpotifyAccountPreferencePublicProfile,
    SpotifyAccountPreferenceTwoFactorAuthentication,
    SpotifyAccountPreferenceWiFiDownloads,
    SpotifyAccountPreferenceCellularDownloads,
    SpotifyAccountPreferenceAppearanceMode,
    SpotifyAccountPreferenceLanguageMode,
    SpotifyAccountPreferenceDownloadQuality
};

typedef NS_ENUM(NSInteger, SpotifyAccountAppearanceMode) {
    SpotifyAccountAppearanceModeDark = 0,
    SpotifyAccountAppearanceModeLight = 1
};

typedef NS_ENUM(NSInteger, SpotifyAccountLanguageMode) {
    SpotifyAccountLanguageModeSimplifiedChinese = 0,
    SpotifyAccountLanguageModeTraditionalChinese = 1,
    SpotifyAccountLanguageModeEnglish = 2
};

typedef NS_ENUM(NSInteger, SpotifyAccountDownloadQuality) {
    SpotifyAccountDownloadQualityAutomatic = 0,
    SpotifyAccountDownloadQualityHigh = 1,
    SpotifyAccountDownloadQualityVeryHigh = 2
};

@interface SpotifyAccountPreferencesStore : NSObject

@property (nonatomic, assign, readonly) double cacheSizeMB;
@property (nonatomic, copy, readonly) NSString *profileBio;

+ (instancetype)sharedStore;

- (BOOL)boolForPreference:(SpotifyAccountPreference)preference;
- (void)setBool:(BOOL)value
   forPreference:(SpotifyAccountPreference)preference;

- (NSInteger)integerForPreference:(SpotifyAccountPreference)preference;
- (void)setInteger:(NSInteger)value
      forPreference:(SpotifyAccountPreference)preference;

- (void)setProfileBio:(NSString *)profileBio;
- (void)clearCache;

@end

NS_ASSUME_NONNULL_END
