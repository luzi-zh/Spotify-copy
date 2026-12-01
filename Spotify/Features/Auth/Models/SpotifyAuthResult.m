//
//  SpotifyAuthResult.m
//  Spotify
//

#import "SpotifyAuthResult.h"

@interface SpotifyAuthResult ()

@property (nonatomic, copy, readwrite) NSString *account;
@property (nonatomic, copy, readwrite) NSString *displayName;
@property (nonatomic, assign, readwrite, getter=isGuest) BOOL guest;
@property (nonatomic, assign, readwrite) long long remoteUserID;
@property (nonatomic, copy, readwrite, nullable) NSString *avatarURLString;
@property (nonatomic, copy, readwrite, nullable) NSString *cookie;

@end

@implementation SpotifyAuthResult

+ (instancetype)memberResultWithAccount:(NSString *)account displayName:(NSString *)displayName {
    return [self memberResultWithAccount:account
                             displayName:displayName
                            remoteUserID:0
                         avatarURLString:nil
                                  cookie:nil];
}

+ (instancetype)memberResultWithAccount:(NSString *)account
                            displayName:(NSString *)displayName
                           remoteUserID:(long long)remoteUserID
                        avatarURLString:(NSString *)avatarURLString
                                 cookie:(NSString *)cookie {
    SpotifyAuthResult *result = [[self alloc] init];
    result.account = account;
    result.displayName = displayName.length > 0 ? displayName : account;
    result.guest = NO;
    result.remoteUserID = remoteUserID;
    result.avatarURLString = avatarURLString;
    result.cookie = cookie;
    return result;
}

+ (instancetype)guestResult {
    SpotifyAuthResult *result = [[self alloc] init];
    result.account = @"guest-local";
    result.displayName = @"游客";
    result.guest = YES;
    return result;
}

@end
