//
//  SpotifyAPIClient.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyAPITask.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAPIHTTPMethod) {
    SpotifyAPIHTTPMethodGET = 0,
    SpotifyAPIHTTPMethodPOST = 1
};

typedef NS_ENUM(NSInteger, SpotifyAPICachePolicy) {
    /// Uses NSURLRequestUseProtocolCachePolicy without in-memory TTL caching.
    SpotifyAPICachePolicyUseProtocol = 0,
    /// Checks 5-minute in-memory NSCache before falling back to protocol-cached network request.
    SpotifyAPICachePolicyMemoryThenNetwork = 1,
    /// Bypasses both in-memory cache and local HTTP cache (used for pull-to-refresh and mutations).
    SpotifyAPICachePolicyReloadIgnoringCache = 2
};

typedef void (^SpotifyAPIClientCompletion)(NSDictionary<NSString *, id> * _Nullable response,
                                           NSError * _Nullable error);

@interface SpotifyAPIClient : NSObject

@property (nonatomic, copy, readonly) NSString *baseURLString;
@property (nonatomic, copy, readonly, nullable) NSString *sessionCookie;
@property (nonatomic, assign, readonly, getter=isNetworkReachable) BOOL networkReachable;
/// In-memory cache TTL in seconds. Defaults to 300 seconds (5 minutes).
@property (nonatomic, assign) NSTimeInterval memoryCacheTTL;
/// Base backoff delay in seconds for single GET retry. Defaults to 0.5 seconds.
@property (nonatomic, assign) NSTimeInterval retryDelay;

+ (instancetype)sharedClient;

- (instancetype)initWithBaseURLString:(NSString *)baseURLString
                 sessionConfiguration:(nullable NSURLSessionConfiguration *)sessionConfiguration
                       persistCookies:(BOOL)persistCookies NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithBaseURLString:(NSString *)baseURLString
                              session:(NSURLSession *)session
                       persistCookies:(BOOL)persistCookies;

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                      completion:(SpotifyAPIClientCompletion)completion;

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                     cachePolicy:(SpotifyAPICachePolicy)cachePolicy
                      completion:(SpotifyAPIClientCompletion)completion;

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                     cachePolicy:(SpotifyAPICachePolicy)cachePolicy
          allowingBusinessErrors:(BOOL)allowBusinessErrors
                      completion:(SpotifyAPIClientCompletion)completion;

- (nullable SpotifyAPITask *)POST:(NSString *)path
                             body:(nullable NSDictionary<NSString *, id> *)body
                       completion:(SpotifyAPIClientCompletion)completion;

- (nullable SpotifyAPITask *)POST:(NSString *)path
                             body:(nullable NSDictionary<NSString *, id> *)body
           allowingBusinessErrors:(BOOL)allowBusinessErrors
                       completion:(SpotifyAPIClientCompletion)completion;

- (nullable SpotifyAPITask *)requestWithMethod:(SpotifyAPIHTTPMethod)method
                                          path:(NSString *)path
                                         query:(nullable NSDictionary<NSString *, id> *)query
                                          body:(nullable NSDictionary<NSString *, id> *)body
                                   cachePolicy:(SpotifyAPICachePolicy)cachePolicy
                        allowingBusinessErrors:(BOOL)allowBusinessErrors
                                    completion:(SpotifyAPIClientCompletion)completion;

- (void)setSessionCookie:(nullable NSString *)sessionCookie;
- (void)clearCookies;
- (void)clearMemoryCache;

@end

NS_ASSUME_NONNULL_END
