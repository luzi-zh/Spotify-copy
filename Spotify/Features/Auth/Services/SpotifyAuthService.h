//
//  SpotifyAuthService.h
//  Spotify
//

#import <Foundation/Foundation.h>

@class SpotifyAPIClient;
@class SpotifyAuthResult;
@class SpotifyLocalAccountStore;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyAuthServiceCompletion)(
    SpotifyAuthResult * _Nullable result,
    NSError * _Nullable error);

typedef void (^SpotifyQRCodeRequestCompletion)(
    NSString * _Nullable key,
    NSData * _Nullable imageData,
    NSError * _Nullable error);

typedef void (^SpotifyQRCodeCheckCompletion)(
    NSInteger status,
    SpotifyAuthResult * _Nullable result,
    NSError * _Nullable error);

@interface SpotifyAuthService : NSObject

- (instancetype)initWithAPIClient:(SpotifyAPIClient *)apiClient
                localAccountStore:(SpotifyLocalAccountStore *)accountStore;

- (void)sendCodeForPhone:(NSString *)phone
              completion:(void (^)(BOOL success, NSError * _Nullable error))completion;
- (void)verifyCode:(NSString *)captcha
          forPhone:(NSString *)phone
        completion:(void (^)(BOOL verified, NSError * _Nullable error))completion;
- (void)loginWithPhone:(NSString *)phone
                captcha:(NSString *)captcha
             completion:(SpotifyAuthServiceCompletion)completion;
- (void)loginWithPhone:(NSString *)phone
               password:(NSString *)password
             completion:(SpotifyAuthServiceCompletion)completion;
- (void)registerWithPhone:(NSString *)phone
                  captcha:(NSString *)captcha
                 password:(NSString *)password
                 nickname:(NSString *)nickname
               completion:(SpotifyAuthServiceCompletion)completion;
- (void)logoutWithCompletion:(void (^)(NSError * _Nullable error))completion;

- (void)requestQRCodeWithCompletion:(SpotifyQRCodeRequestCompletion)completion;
- (void)checkQRCodeWithKey:(NSString *)key
                completion:(SpotifyQRCodeCheckCompletion)completion;

- (void)cancel;

@end

NS_ASSUME_NONNULL_END
