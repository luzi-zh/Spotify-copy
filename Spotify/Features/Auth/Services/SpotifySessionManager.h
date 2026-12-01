//
//  SpotifySessionManager.h
//  Spotify
//

#import <Foundation/Foundation.h>

@class UIImage;

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifySessionDidChangeNotification;

typedef NS_ENUM(NSInteger, SpotifyAccountType) {
    SpotifyAccountTypeMember = 0,
    SpotifyAccountTypeGuest = 1
};

@interface SpotifySessionManager : NSObject

@property (nonatomic, assign, readonly, getter=isAuthenticated) BOOL authenticated;
@property (nonatomic, copy, readonly, nullable) NSString *account;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, assign, readonly) SpotifyAccountType accountType;
@property (nonatomic, assign, readonly, getter=isGuest) BOOL guest;
@property (nonatomic, assign, readonly) long long remoteUserID;
@property (nonatomic, copy, readonly, nullable) NSString *avatarURLString;
@property (nonatomic, strong, readonly, nullable) UIImage *customAvatarImage;
@property (nonatomic, assign, readonly) BOOL hasRemoteAccount;

+ (instancetype)sharedManager;

- (void)signInWithAccount:(NSString *)account displayName:(NSString *)displayName;
- (void)signInWithAccount:(NSString *)account
              displayName:(NSString *)displayName
             remoteUserID:(long long)remoteUserID
          avatarURLString:(nullable NSString *)avatarURLString
             sessionCookie:(nullable NSString *)sessionCookie;
- (void)updateDisplayName:(NSString *)displayName;
- (void)updateAvatarImage:(nullable UIImage *)image;
- (void)startGuestSession;
- (void)signOut;

@end

NS_ASSUME_NONNULL_END
