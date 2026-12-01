//
//  SpotifyAPIError.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSErrorDomain const SpotifyAPIErrorDomain;
FOUNDATION_EXPORT NSErrorUserInfoKey const SpotifyAPIErrorKindUserInfoKey;
FOUNDATION_EXPORT NSErrorUserInfoKey const SpotifyAPIErrorHTTPStatusCodeUserInfoKey;
FOUNDATION_EXPORT NSErrorUserInfoKey const SpotifyAPIErrorBusinessCodeUserInfoKey;
FOUNDATION_EXPORT NSNotificationName const SpotifyAPISessionExpiredNotification;

typedef NS_ENUM(NSInteger, SpotifyAPIErrorKind) {
    SpotifyAPIErrorKindNetwork = 1,
    SpotifyAPIErrorKindHTTP = 2,
    SpotifyAPIErrorKindBusiness = 3,
    SpotifyAPIErrorKindParsing = 4,
    SpotifyAPIErrorKindCancelled = 5
};

@interface SpotifyAPIError : NSObject

+ (NSError *)networkErrorFromUnderlyingError:(NSError *)underlyingError;
+ (NSError *)httpErrorWithStatusCode:(NSInteger)statusCode
                             payload:(nullable NSDictionary<NSString *, id> *)payload;
+ (NSError *)businessErrorWithCode:(NSInteger)businessCode
                           message:(nullable NSString *)message
                    httpStatusCode:(NSInteger)httpStatusCode;
+ (NSError *)parsingErrorWithMessage:(nullable NSString *)message
                     underlyingError:(nullable NSError *)underlyingError;
+ (NSError *)cancelledError;

+ (SpotifyAPIErrorKind)kindForError:(nullable NSError *)error;
+ (BOOL)isCancelledError:(nullable NSError *)error;
+ (BOOL)isSessionExpiredError:(nullable NSError *)error;

/// Inspects both top-level `code` and nested `body.code` in a NetEase payload.
/// Returns 0 if no non-200 error code is found; otherwise returns the error code
/// and optionally populates `outMessage`.
+ (NSInteger)businessErrorCodeFromPayload:(nullable NSDictionary<NSString *, id> *)payload
                                  message:(NSString * _Nullable * _Nullable)outMessage;

@end

NS_ASSUME_NONNULL_END
