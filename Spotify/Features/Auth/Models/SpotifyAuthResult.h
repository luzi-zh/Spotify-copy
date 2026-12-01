//
//  SpotifyAuthResult.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthResult : NSObject

@property (nonatomic, copy, readonly) NSString *account;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, assign, readonly, getter=isGuest) BOOL guest;
@property (nonatomic, assign, readonly) long long remoteUserID;
@property (nonatomic, copy, readonly, nullable) NSString *avatarURLString;
@property (nonatomic, copy, readonly, nullable) NSString *cookie;

+ (instancetype)memberResultWithAccount:(NSString *)account displayName:(NSString *)displayName;
+ (instancetype)memberResultWithAccount:(NSString *)account
                            displayName:(NSString *)displayName
                           remoteUserID:(long long)remoteUserID
                        avatarURLString:(nullable NSString *)avatarURLString
                                 cookie:(nullable NSString *)cookie;
+ (instancetype)guestResult;

@end

NS_ASSUME_NONNULL_END
