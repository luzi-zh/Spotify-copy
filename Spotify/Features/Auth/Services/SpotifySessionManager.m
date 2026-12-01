//
//  SpotifySessionManager.m
//  Spotify
//

#import "SpotifySessionManager.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAvatarStore.h"
#import "SpotifyLocalAccountStore.h"
#import <UIKit/UIKit.h>

NSNotificationName const SpotifySessionDidChangeNotification =
    @"SpotifySessionDidChangeNotification";

static NSString * const SpotifyAuthenticatedDefaultsKey = @"SpotifyLocalAuthenticated";
static NSString * const SpotifyAccountDefaultsKey = @"SpotifyLocalAccount";
static NSString * const SpotifyDisplayNameDefaultsKey = @"SpotifyLocalDisplayName";
static NSString * const SpotifyAccountTypeDefaultsKey = @"SpotifyLocalAccountType";
static NSString * const SpotifyRemoteUserIDDefaultsKey = @"SpotifyNetEaseUserID";
static NSString * const SpotifyAvatarURLDefaultsKey = @"SpotifyNetEaseAvatarURL";

@interface SpotifySessionManager ()

@property (nonatomic, assign, readwrite, getter=isAuthenticated) BOOL authenticated;
@property (nonatomic, copy, readwrite, nullable) NSString *account;
@property (nonatomic, copy, readwrite) NSString *displayName;
@property (nonatomic, assign, readwrite) SpotifyAccountType accountType;
@property (nonatomic, assign, readwrite, getter=isGuest) BOOL guest;
@property (nonatomic, assign, readwrite) long long remoteUserID;
@property (nonatomic, copy, readwrite, nullable) NSString *avatarURLString;

@end

@implementation SpotifySessionManager

+ (instancetype)sharedManager {
    static SpotifySessionManager *manager;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        manager = [[self alloc] init];
    });
    return manager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        _authenticated = [defaults boolForKey:SpotifyAuthenticatedDefaultsKey];
        _account = [defaults stringForKey:SpotifyAccountDefaultsKey];
        _displayName = [defaults stringForKey:SpotifyDisplayNameDefaultsKey] ?: @"音乐爱好者";
        _accountType = [defaults integerForKey:SpotifyAccountTypeDefaultsKey];
        _guest = _accountType == SpotifyAccountTypeGuest;
        _remoteUserID = [[defaults objectForKey:SpotifyRemoteUserIDDefaultsKey]
            longLongValue];
        _avatarURLString = [defaults stringForKey:SpotifyAvatarURLDefaultsKey];
    }
    return self;
}

- (void)signInWithAccount:(NSString *)account displayName:(NSString *)displayName {
    [self signInWithAccount:account
                displayName:displayName
               remoteUserID:0
            avatarURLString:nil
               sessionCookie:nil];
}

- (void)signInWithAccount:(NSString *)account
              displayName:(NSString *)displayName
             remoteUserID:(long long)remoteUserID
          avatarURLString:(NSString *)avatarURLString
             sessionCookie:(NSString *)sessionCookie {
    NSString *safeAccount = [account copy] ?: @"本地账号";
    NSString *safeDisplayName = [displayName copy] ?: safeAccount;
    self.authenticated = YES;
    self.account = safeAccount;
    self.displayName = safeDisplayName;
    self.accountType = SpotifyAccountTypeMember;
    self.guest = NO;
    self.remoteUserID = remoteUserID;
    self.avatarURLString = [avatarURLString copy];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:YES forKey:SpotifyAuthenticatedDefaultsKey];
    [defaults setObject:safeAccount forKey:SpotifyAccountDefaultsKey];
    [defaults setObject:safeDisplayName forKey:SpotifyDisplayNameDefaultsKey];
    [defaults setInteger:SpotifyAccountTypeMember forKey:SpotifyAccountTypeDefaultsKey];
    [defaults setObject:@(self.remoteUserID)
                 forKey:SpotifyRemoteUserIDDefaultsKey];
    if (self.avatarURLString.length > 0) {
        [defaults setObject:self.avatarURLString forKey:SpotifyAvatarURLDefaultsKey];
    } else {
        [defaults removeObjectForKey:SpotifyAvatarURLDefaultsKey];
    }
    [[SpotifyAPIClient sharedClient] setSessionCookie:sessionCookie];
    [defaults synchronize];
    [self notifySessionChanged];
}

- (void)startGuestSession {
    self.authenticated = YES;
    self.account = @"guest-local";
    self.displayName = @"游客";
    self.accountType = SpotifyAccountTypeGuest;
    self.guest = YES;
    self.remoteUserID = 0;
    self.avatarURLString = nil;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:YES forKey:SpotifyAuthenticatedDefaultsKey];
    [defaults setObject:self.account forKey:SpotifyAccountDefaultsKey];
    [defaults setObject:self.displayName forKey:SpotifyDisplayNameDefaultsKey];
    [defaults setInteger:SpotifyAccountTypeGuest forKey:SpotifyAccountTypeDefaultsKey];
    [defaults removeObjectForKey:SpotifyRemoteUserIDDefaultsKey];
    [defaults removeObjectForKey:SpotifyAvatarURLDefaultsKey];
    [[SpotifyAPIClient sharedClient] clearCookies];
    [defaults synchronize];
    [self notifySessionChanged];
}

- (void)updateDisplayName:(NSString *)displayName {
    NSString *trimmed =
        [displayName stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return;
    }
    self.displayName = trimmed;
    [[NSUserDefaults standardUserDefaults]
        setObject:trimmed
           forKey:SpotifyDisplayNameDefaultsKey];
    if (!self.isGuest && self.account.length > 0) {
        [[SpotifyLocalAccountStore sharedStore] updateNickname:trimmed
                                                      forPhone:self.account];
    }
    [self notifySessionChanged];
}

- (nullable UIImage *)customAvatarImage {
    return [[SpotifyAvatarStore sharedStore] avatarImageForAccount:self.account];
}

- (void)updateAvatarImage:(nullable UIImage *)image {
    if (image != nil) {
        [[SpotifyAvatarStore sharedStore] saveAvatarImage:image forAccount:self.account];
    } else {
        [[SpotifyAvatarStore sharedStore] removeAvatarImageForAccount:self.account];
    }
    [self notifySessionChanged];
}

- (void)signOut {
    self.authenticated = NO;
    self.account = nil;
    self.displayName = @"音乐爱好者";
    self.accountType = SpotifyAccountTypeMember;
    self.guest = NO;
    self.remoteUserID = 0;
    self.avatarURLString = nil;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:NO forKey:SpotifyAuthenticatedDefaultsKey];
    [defaults removeObjectForKey:SpotifyAccountDefaultsKey];
    [defaults removeObjectForKey:SpotifyDisplayNameDefaultsKey];
    [defaults removeObjectForKey:SpotifyAccountTypeDefaultsKey];
    [defaults removeObjectForKey:SpotifyRemoteUserIDDefaultsKey];
    [defaults removeObjectForKey:SpotifyAvatarURLDefaultsKey];
    [[SpotifyAPIClient sharedClient] clearCookies];
    [defaults synchronize];
    [self notifySessionChanged];
}

- (BOOL)hasRemoteAccount {
    return !self.isGuest && self.remoteUserID > 0;
}

- (void)notifySessionChanged {
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifySessionDidChangeNotification
                      object:self];
}

@end
