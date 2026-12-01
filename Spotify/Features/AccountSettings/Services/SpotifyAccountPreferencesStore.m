//
//  SpotifyAccountPreferencesStore.m
//  Spotify
//

#import "SpotifyAccountPreferencesStore.h"
#import "SpotifyAPIClient.h"
#import "SpotifyImageLoader.h"

NSNotificationName const SpotifyAccountPreferencesDidChangeNotification =
    @"SpotifyAccountPreferencesDidChangeNotification";

static NSString * const SpotifyAccountCacheSizeDefaultsKey =
    @"SpotifyAccountCacheSizeMB";
static NSString * const SpotifyAccountProfileBioDefaultsKey =
    @"SpotifyAccountProfileBio";
static const double SpotifyAccountDefaultCacheSizeMB = 78.4;

static NSString *SpotifyAccountDefaultPreferenceKey(
    SpotifyAccountPreference preference);

@implementation SpotifyAccountPreferencesStore

+ (instancetype)sharedStore {
    static SpotifyAccountPreferencesStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        if (![defaults objectForKey:SpotifyAccountDefaultPreferenceKey(
                SpotifyAccountPreferenceLanguageMode)]) {
            [defaults setInteger:SpotifyAccountLanguageModeSimplifiedChinese
                          forKey:SpotifyAccountDefaultPreferenceKey(
                              SpotifyAccountPreferenceLanguageMode)];
        }
        if (![defaults objectForKey:SpotifyAccountDefaultPreferenceKey(
                SpotifyAccountPreferenceDownloadQuality)]) {
            [defaults setInteger:SpotifyAccountDownloadQualityAutomatic
                          forKey:SpotifyAccountDefaultPreferenceKey(
                              SpotifyAccountPreferenceDownloadQuality)];
        }
        if (![defaults objectForKey:SpotifyAccountCacheSizeDefaultsKey]) {
            [defaults setDouble:SpotifyAccountDefaultCacheSizeMB
                         forKey:SpotifyAccountCacheSizeDefaultsKey];
        }
        if (![defaults objectForKey:SpotifyAccountProfileBioDefaultsKey]) {
            [defaults setObject:@"把日常过成自己的声音。"
                         forKey:SpotifyAccountProfileBioDefaultsKey];
        }
    }
    return self;
}

- (double)cacheSizeMB {
    return [[NSUserDefaults standardUserDefaults]
        doubleForKey:SpotifyAccountCacheSizeDefaultsKey];
}

- (NSString *)profileBio {
    NSString *bio = [[NSUserDefaults standardUserDefaults]
        stringForKey:SpotifyAccountProfileBioDefaultsKey];
    return bio.length > 0 ? bio : @"把日常过成自己的声音。";
}

- (BOOL)boolForPreference:(SpotifyAccountPreference)preference {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *key = SpotifyAccountDefaultPreferenceKey(preference);
    id value = [defaults objectForKey:key];
    if (value) {
        return [defaults boolForKey:key];
    }
    switch (preference) {
        case SpotifyAccountPreferenceNewReleaseNotifications:
        case SpotifyAccountPreferencePodcastNotifications:
        case SpotifyAccountPreferenceSocialNotifications:
        case SpotifyAccountPreferencePublicProfile:
        case SpotifyAccountPreferenceWiFiDownloads:
            return YES;
        default:
            return NO;
    }
}

- (void)setBool:(BOOL)value
   forPreference:(SpotifyAccountPreference)preference {
    [[NSUserDefaults standardUserDefaults]
        setBool:value
        forKey:SpotifyAccountDefaultPreferenceKey(preference)];
    [self notifyChanged];
}

- (NSInteger)integerForPreference:(SpotifyAccountPreference)preference {
    return [[NSUserDefaults standardUserDefaults]
        integerForKey:SpotifyAccountDefaultPreferenceKey(preference)];
}

- (void)setInteger:(NSInteger)value
      forPreference:(SpotifyAccountPreference)preference {
    [[NSUserDefaults standardUserDefaults]
        setInteger:value
            forKey:SpotifyAccountDefaultPreferenceKey(preference)];
    [self notifyChanged];
}

- (void)setProfileBio:(NSString *)profileBio {
    NSString *trimmed =
        [profileBio stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [[NSUserDefaults standardUserDefaults]
        setObject:trimmed.length > 0 ? trimmed : @""
                 forKey:SpotifyAccountProfileBioDefaultsKey];
    [self notifyChanged];
}

- (void)clearCache {
    [[SpotifyImageLoader sharedLoader] clearCache];
    [[SpotifyAPIClient sharedClient] clearMemoryCache];
    [[NSUserDefaults standardUserDefaults]
        setDouble:0.0
           forKey:SpotifyAccountCacheSizeDefaultsKey];
    [self notifyChanged];
}

- (void)notifyChanged {
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyAccountPreferencesDidChangeNotification
                      object:self];
}

static NSString *SpotifyAccountDefaultPreferenceKey(
    SpotifyAccountPreference preference) {
    switch (preference) {
        case SpotifyAccountPreferenceNewReleaseNotifications:
            return @"SpotifyAccountNewReleaseNotifications";
        case SpotifyAccountPreferencePodcastNotifications:
            return @"SpotifyAccountPodcastNotifications";
        case SpotifyAccountPreferenceSocialNotifications:
            return @"SpotifyAccountSocialNotifications";
        case SpotifyAccountPreferenceEmailNotifications:
            return @"SpotifyAccountEmailNotifications";
        case SpotifyAccountPreferencePublicProfile:
            return @"SpotifyAccountPublicProfile";
        case SpotifyAccountPreferenceTwoFactorAuthentication:
            return @"SpotifyAccountTwoFactorAuthentication";
        case SpotifyAccountPreferenceWiFiDownloads:
            return @"SpotifyAccountWiFiDownloads";
        case SpotifyAccountPreferenceCellularDownloads:
            return @"SpotifyAccountCellularDownloads";
        case SpotifyAccountPreferenceAppearanceMode:
            return @"SpotifyAccountAppearanceMode";
        case SpotifyAccountPreferenceLanguageMode:
            return @"SpotifyAccountLanguageMode";
        case SpotifyAccountPreferenceDownloadQuality:
            return @"SpotifyAccountDownloadQuality";
    }
    return @"";
}

@end
