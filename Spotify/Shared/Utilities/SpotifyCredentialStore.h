//
//  SpotifyCredentialStore.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyCredentialStore : NSObject

+ (instancetype)sharedStore;

- (nullable NSString *)sessionCookie;
- (BOOL)saveSessionCookie:(nullable NSString *)sessionCookie;

@end

NS_ASSUME_NONNULL_END
