//
//  SpotifyAPIClient.m
//  Spotify
//

#import "SpotifyAPIClient.h"
#import "SpotifyAPIError.h"
#import "SpotifyCredentialStore.h"
#import "SpotifyJSON.h"
#import "SpotifyLaunchConfiguration.h"
#import <AFNetworking/AFNetworking.h>

static NSString * const SpotifyLegacySessionCookieDefaultsKey =
    @"SpotifyNetEaseSessionCookie";
static const NSTimeInterval SpotifyAPIDefaultMemoryCacheTTL = 300.0;
static const NSTimeInterval SpotifyAPIDefaultRetryDelay = 0.5;
static const NSUInteger SpotifyAPIMemoryCacheCountLimit = 120;

static BOOL SpotifyAPIIsSensitiveKey(NSString *key) {
    NSString *lower = key.lowercaseString;
    return [lower isEqualToString:@"password"] ||
           [lower isEqualToString:@"md5_password"] ||
           [lower isEqualToString:@"captcha"] ||
           [lower isEqualToString:@"cookie"] ||
           [lower isEqualToString:@"token"] ||
           [lower isEqualToString:@"secret"];
}

@interface SpotifyAPICacheEntry : NSObject

@property (nonatomic, copy) NSDictionary<NSString *, id> *payload;
@property (nonatomic, strong) NSDate *storedAt;

@end

@implementation SpotifyAPICacheEntry
@end

@interface SpotifyAPIWaiter : NSObject

@property (nonatomic, strong) SpotifyAPITask *task;
@property (nonatomic, copy) SpotifyAPIClientCompletion completion;

@end

@implementation SpotifyAPIWaiter
@end

@interface SpotifyAPIInFlightOperation : NSObject

@property (nonatomic, copy) NSString *requestKey;
@property (nonatomic, assign) SpotifyAPIHTTPMethod method;
@property (nonatomic, copy) NSString *path;
@property (nonatomic, strong) NSURLRequest *request;
@property (nonatomic, assign) BOOL allowBusinessErrors;
@property (nonatomic, assign) BOOL shouldCacheOnSuccess;
@property (nonatomic, copy) NSString *cacheKey;
@property (nonatomic, assign) NSInteger attemptCount;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, strong, nullable) NSURLSessionDataTask *dataTask;
@property (nonatomic, strong, nullable) dispatch_source_t retryTimer;
@property (nonatomic, strong) NSMutableArray<SpotifyAPIWaiter *> *waiters;
@property (nonatomic, assign) CFAbsoluteTime startedAt;

@end

@implementation SpotifyAPIInFlightOperation

- (instancetype)init {
    self = [super init];
    if (self) {
        _waiters = [NSMutableArray array];
    }
    return self;
}

@end

@interface SpotifyAPIClient ()

@property (nonatomic, copy, readwrite) NSString *baseURLString;
@property (nonatomic, copy, readwrite, nullable) NSString *sessionCookie;
@property (nonatomic, strong) AFHTTPSessionManager *sessionManager;
@property (nonatomic, assign) BOOL persistCookies;
@property (nonatomic, strong) dispatch_queue_t stateQueue;
@property (nonatomic, strong) NSCache<NSString *, SpotifyAPICacheEntry *> *memoryCache;
@property (nonatomic, strong) NSMutableDictionary<NSString *, SpotifyAPIInFlightOperation *> *inFlightOperations;

@end

@implementation SpotifyAPIClient

+ (instancetype)sharedClient {
    static SpotifyAPIClient *client;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        client = [[self alloc] init];
    });
    return client;
}

- (instancetype)init {
    NSString *configuredURL = [SpotifyLaunchConfiguration apiBaseURLString];
    if (configuredURL.length == 0) {
        configuredURL = @"http://localhost:3000";
    }

    NSURLSessionConfiguration *configuration =
        [NSURLSessionConfiguration defaultSessionConfiguration];
    configuration.timeoutIntervalForRequest = 10.0;
    configuration.timeoutIntervalForResource = 20.0;
    configuration.requestCachePolicy = NSURLRequestUseProtocolCachePolicy;

    self = [self initWithBaseURLString:configuredURL
                   sessionConfiguration:configuration
                         persistCookies:YES];
    if (self) {
        [self.sessionManager.reachabilityManager startMonitoring];
    }
    return self;
}

- (instancetype)initWithBaseURLString:(NSString *)baseURLString
                              session:(NSURLSession *)session
                       persistCookies:(BOOL)persistCookies {
    NSURLSessionConfiguration *configuration = session.configuration;
    if (configuration == nil) {
        configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
    }
    return [self initWithBaseURLString:baseURLString
                   sessionConfiguration:configuration
                         persistCookies:persistCookies];
}

- (instancetype)initWithBaseURLString:(NSString *)baseURLString
                 sessionConfiguration:(nullable NSURLSessionConfiguration *)sessionConfiguration
                       persistCookies:(BOOL)persistCookies {
    self = [super init];
    if (self) {
        NSString *normalizedURL = baseURLString.length > 0
            ? baseURLString
            : @"http://localhost:3000";
        while ([normalizedURL hasSuffix:@"/"]) {
            normalizedURL = [normalizedURL substringToIndex:normalizedURL.length - 1];
        }
        _baseURLString = [normalizedURL copy];
        _persistCookies = persistCookies;
        _memoryCacheTTL = SpotifyAPIDefaultMemoryCacheTTL;
        _retryDelay = SpotifyAPIDefaultRetryDelay;
        _stateQueue = dispatch_queue_create("com.spotify.apiclient.state", DISPATCH_QUEUE_SERIAL);
        _memoryCache = [[NSCache alloc] init];
        _memoryCache.countLimit = SpotifyAPIMemoryCacheCountLimit;
        _inFlightOperations = [NSMutableDictionary dictionary];

        NSURLSessionConfiguration *effectiveConfig = sessionConfiguration
            ?: [NSURLSessionConfiguration defaultSessionConfiguration];
        NSURL *baseURL = [NSURL URLWithString:_baseURLString];
        AFHTTPSessionManager *manager =
            [[AFHTTPSessionManager alloc] initWithBaseURL:baseURL
                                     sessionConfiguration:effectiveConfig];

        AFHTTPRequestSerializer *requestSerializer = [AFHTTPRequestSerializer serializer];
        requestSerializer.timeoutInterval = 10.0;
        [requestSerializer setValue:@"application/json" forHTTPHeaderField:@"Accept"];
        [requestSerializer setValue:@"Spotify-iOS/1.0" forHTTPHeaderField:@"User-Agent"];
        manager.requestSerializer = requestSerializer;

        AFJSONResponseSerializer *responseSerializer = [AFJSONResponseSerializer serializer];
        responseSerializer.acceptableStatusCodes =
            [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(100, 500)];
        responseSerializer.acceptableContentTypes = [NSSet setWithObjects:
            @"application/json", @"text/json", @"text/javascript",
            @"text/plain", @"text/html", nil];
        manager.responseSerializer = responseSerializer;
        manager.completionQueue = _stateQueue;
        _sessionManager = manager;

        if (persistCookies) {
            _sessionCookie = [[SpotifyCredentialStore sharedStore] sessionCookie];
            if (_sessionCookie.length == 0) {
                NSString *legacyCookie = [[NSUserDefaults standardUserDefaults]
                    stringForKey:SpotifyLegacySessionCookieDefaultsKey];
                if (legacyCookie.length > 0 &&
                    [[SpotifyCredentialStore sharedStore]
                        saveSessionCookie:legacyCookie]) {
                    _sessionCookie = [legacyCookie copy];
                    [[NSUserDefaults standardUserDefaults]
                        removeObjectForKey:SpotifyLegacySessionCookieDefaultsKey];
                }
            }
        }
    }
    return self;
}

- (void)dealloc {
    [_sessionManager.reachabilityManager stopMonitoring];
    [_sessionManager invalidateSessionCancelingTasks:YES resetSession:NO];
}

- (BOOL)isNetworkReachable {
    AFNetworkReachabilityManager *reachability = self.sessionManager.reachabilityManager;
    if (reachability.networkReachabilityStatus == AFNetworkReachabilityStatusUnknown) {
        return YES;
    }
    return reachability.isReachable;
}

#pragma mark - Convenience Methods

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                      completion:(SpotifyAPIClientCompletion)completion {
    return [self GET:path
               query:query
         cachePolicy:SpotifyAPICachePolicyUseProtocol
allowingBusinessErrors:NO
          completion:completion];
}

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                     cachePolicy:(SpotifyAPICachePolicy)cachePolicy
                      completion:(SpotifyAPIClientCompletion)completion {
    return [self GET:path
               query:query
         cachePolicy:cachePolicy
allowingBusinessErrors:NO
          completion:completion];
}

- (nullable SpotifyAPITask *)GET:(NSString *)path
                           query:(nullable NSDictionary<NSString *, id> *)query
                     cachePolicy:(SpotifyAPICachePolicy)cachePolicy
          allowingBusinessErrors:(BOOL)allowBusinessErrors
                      completion:(SpotifyAPIClientCompletion)completion {
    return [self requestWithMethod:SpotifyAPIHTTPMethodGET
                              path:path
                             query:query
                              body:nil
                       cachePolicy:cachePolicy
            allowingBusinessErrors:allowBusinessErrors
                        completion:completion];
}

- (nullable SpotifyAPITask *)POST:(NSString *)path
                             body:(nullable NSDictionary<NSString *, id> *)body
                       completion:(SpotifyAPIClientCompletion)completion {
    return [self POST:path
                 body:body
allowingBusinessErrors:NO
           completion:completion];
}

- (nullable SpotifyAPITask *)POST:(NSString *)path
                             body:(nullable NSDictionary<NSString *, id> *)body
           allowingBusinessErrors:(BOOL)allowBusinessErrors
                       completion:(SpotifyAPIClientCompletion)completion {
    return [self requestWithMethod:SpotifyAPIHTTPMethodPOST
                              path:path
                             query:nil
                              body:body
                       cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
            allowingBusinessErrors:allowBusinessErrors
                        completion:completion];
}

#pragma mark - Core Request Execution

- (nullable SpotifyAPITask *)requestWithMethod:(SpotifyAPIHTTPMethod)method
                                          path:(NSString *)path
                                         query:(nullable NSDictionary<NSString *, id> *)query
                                          body:(nullable NSDictionary<NSString *, id> *)body
                                   cachePolicy:(SpotifyAPICachePolicy)cachePolicy
                        allowingBusinessErrors:(BOOL)allowBusinessErrors
                                    completion:(SpotifyAPIClientCompletion)completion {
    if (completion == nil) {
        return nil;
    }
    if (path.length == 0) {
        NSError *error = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 路径为空"
                                                  underlyingError:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, error);
        });
        return nil;
    }

    NSString *pathWithSlash = [path hasPrefix:@"/"]
        ? path
        : [@"/" stringByAppendingString:path];
    NSString *URLString = [self.baseURLString stringByAppendingString:pathWithSlash];
    if ([NSURL URLWithString:URLString] == nil) {
        NSError *error = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 地址无效"
                                                  underlyingError:nil];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, error);
        });
        return nil;
    }

    // Separate sensitive parameters from URL query.
    // Cookie always goes into the Cookie HTTP header; password/captcha never enter the URL.
    NSMutableDictionary<NSString *, id> *safeQuery = [NSMutableDictionary dictionary];
    NSMutableDictionary<NSString *, id> *safeBody = [NSMutableDictionary dictionary];
    [body enumerateKeysAndObjectsUsingBlock:^(NSString *key, id value, BOOL *stop) {
        if (key.length > 0 && value != nil && value != NSNull.null) {
            safeBody[key] = value;
        }
    }];
    __block NSString *explicitCookie = nil;

    [query enumerateKeysAndObjectsUsingBlock:^(NSString *key, id value, BOOL *stop) {
        if (key.length == 0 || value == nil || value == NSNull.null) {
            return;
        }
        if ([key.lowercaseString isEqualToString:@"cookie"]) {
            explicitCookie = [value description];
            return;
        }
        if (SpotifyAPIIsSensitiveKey(key)) {
            if (method == SpotifyAPIHTTPMethodPOST) {
                safeBody[key] = value;
            }
            return;
        }
        safeQuery[key] = value;
    }];

    id bodyCookie = safeBody[@"cookie"];
    if (bodyCookie != nil && bodyCookie != NSNull.null) {
        explicitCookie = [bodyCookie description];
        [safeBody removeObjectForKey:@"cookie"];
    }

    BOOL isGET = method == SpotifyAPIHTTPMethodGET;
    NSDictionary<NSString *, id> *parameters = nil;
    if (isGET) {
        parameters = safeQuery.count > 0 ? safeQuery : nil;
    } else {
        parameters = safeBody.count > 0 ? safeBody : nil;
    }

    NSError *serializationError = nil;
    NSMutableURLRequest *request = [self.sessionManager.requestSerializer
        requestWithMethod:isGET ? @"GET" : @"POST"
                URLString:URLString
               parameters:parameters
                    error:&serializationError];
    if (request == nil || request.URL == nil || serializationError != nil) {
        NSError *error = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 地址无效"
                                                  underlyingError:serializationError];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(nil, error);
        });
        return nil;
    }

    request.timeoutInterval = 10.0;
    request.cachePolicy = (!isGET || cachePolicy == SpotifyAPICachePolicyReloadIgnoringCache)
        ? NSURLRequestReloadIgnoringLocalCacheData
        : NSURLRequestUseProtocolCachePolicy;

    NSString *cookieHeader = [self sanitizedCookieHeaderFromRawCookie:
        explicitCookie.length > 0 ? explicitCookie : self.sessionCookie];
    if (cookieHeader.length > 0) {
        request.HTTPShouldHandleCookies = NO;
        [request setValue:cookieHeader forHTTPHeaderField:@"Cookie"];
    }

    NSString *cacheKey = [self cacheKeyForPath:pathWithSlash
                                    safeQuery:safeQuery
                                 cookieHeader:cookieHeader];

    // 1. Check 5-minute in-memory cache for eligible GET requests.
    if (isGET && cachePolicy == SpotifyAPICachePolicyMemoryThenNetwork) {
        NSDictionary<NSString *, id> *cachedPayload = [self cachedPayloadForKey:cacheKey];
        if (cachedPayload != nil) {
            SpotifyAPITask *cacheTask = [[SpotifyAPITask alloc] initWithCancelHandler:nil];
            [self debugLogMethod:@"GET" path:pathWithSlash status:@"CACHE HIT" durationMs:0];
            dispatch_async(dispatch_get_main_queue(), ^{
                if (!cacheTask.isCancelled) {
                    completion(cachedPayload, nil);
                }
            });
            return cacheTask;
        }
    }

    NSString *inFlightKey = isGET
        ? [NSString stringWithFormat:@"GET|%@|allow=%d", cacheKey, allowBusinessErrors ? 1 : 0]
        : [NSString stringWithFormat:@"POST|%@|%@", pathWithSlash, NSUUID.UUID.UUIDString];

    __block SpotifyAPITask *returnedTask = nil;
    __weak typeof(self) weakSelf = self;
    dispatch_sync(self.stateQueue, ^{
        SpotifyAPIInFlightOperation *existing = isGET ? self.inFlightOperations[inFlightKey] : nil;
        SpotifyAPIInFlightOperation *operation = existing;
        BOOL joinedExisting = (existing != nil && !existing.finished);

        if (!joinedExisting) {
            operation = [[SpotifyAPIInFlightOperation alloc] init];
            operation.requestKey = inFlightKey;
            operation.method = method;
            operation.path = pathWithSlash;
            operation.request = [request copy];
            operation.allowBusinessErrors = allowBusinessErrors;
            operation.shouldCacheOnSuccess = isGET && !allowBusinessErrors;
            operation.cacheKey = cacheKey;
            operation.startedAt = CFAbsoluteTimeGetCurrent();
            self.inFlightOperations[inFlightKey] = operation;
        }

        SpotifyAPIWaiter *waiter = [[SpotifyAPIWaiter alloc] init];
        waiter.completion = completion;

        __weak SpotifyAPIWaiter *weakWaiter = waiter;
        SpotifyAPITask *task = [[SpotifyAPITask alloc] initWithCancelHandler:^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            dispatch_async(strongSelf.stateQueue, ^{
                __strong SpotifyAPIWaiter *strongWaiter = weakWaiter;
                if (strongWaiter) {
                    [operation.waiters removeObject:strongWaiter];
                }
                if (operation.waiters.count == 0 && !operation.finished) {
                    operation.finished = YES;
                    if (operation.retryTimer != nil) {
                        dispatch_source_cancel(operation.retryTimer);
                        operation.retryTimer = nil;
                    }
                    [operation.dataTask cancel];
                    operation.dataTask = nil;
                    if (strongSelf.inFlightOperations[operation.requestKey] == operation) {
                        [strongSelf.inFlightOperations removeObjectForKey:operation.requestKey];
                    }
                    [strongSelf debugLogMethod:operation.method == SpotifyAPIHTTPMethodPOST ? @"POST" : @"GET"
                                          path:operation.path
                                        status:@"CANCELLED"
                                    durationMs:[strongSelf elapsedMsSince:operation.startedAt]];
                }
            });
        }];
        waiter.task = task;
        [operation.waiters addObject:waiter];
        returnedTask = task;

        if (joinedExisting) {
            [self debugLogMethod:@"GET" path:pathWithSlash status:@"COALESCED" durationMs:0];
        } else {
            [self startDataTaskForOperation:operation];
        }
    });

    return returnedTask;
}

#pragma mark - Network Task & Retry (called on stateQueue)

- (void)startDataTaskForOperation:(SpotifyAPIInFlightOperation *)operation {
    if (operation.finished || operation.waiters.count == 0) {
        return;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *dataTask =
        [self.sessionManager dataTaskWithRequest:operation.request
                                  uploadProgress:nil
                                downloadProgress:nil
                               completionHandler:^(NSURLResponse * _Nonnull response,
                                                   id _Nullable responseObject,
                                                   NSError * _Nullable error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self handleResponseForOperation:operation
                                response:response
                          responseObject:responseObject
                                   error:error];
    }];
    operation.dataTask = dataTask;
    [dataTask resume];
}

- (void)handleResponseForOperation:(SpotifyAPIInFlightOperation *)operation
                          response:(nullable NSURLResponse *)response
                    responseObject:(nullable id)responseObject
                             error:(nullable NSError *)error {
    if (operation.finished) {
        return;
    }
    operation.dataTask = nil;

    NSHTTPURLResponse *HTTPResponse =
        [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
    NSInteger statusCode = HTTPResponse ? HTTPResponse.statusCode : 0;
    BOOL isTransportError = (error != nil &&
                             (HTTPResponse == nil || [error.domain isEqualToString:NSURLErrorDomain]));

    // Single backoff retry for idempotent GET requests on transient errors.
    if (operation.method == SpotifyAPIHTTPMethodGET &&
        operation.attemptCount == 0 &&
        operation.waiters.count > 0 &&
        [self shouldRetryForNetworkError:isTransportError ? error : nil statusCode:statusCode]) {
        operation.attemptCount += 1;
        [self scheduleRetryForOperation:operation];
        return;
    }

    if (isTransportError) {
        NSError *apiError = [SpotifyAPIError networkErrorFromUnderlyingError:error];
        [self finishOperation:operation payload:nil error:apiError statusCode:statusCode];
        return;
    }

    NSDictionary<NSString *, id> *payload = [SpotifyJSON dictionaryFromObject:responseObject];

    if (statusCode < 200 || statusCode >= 300) {
        NSError *httpError = [SpotifyAPIError httpErrorWithStatusCode:statusCode
                                                              payload:payload];
        [self finishOperation:operation payload:nil error:httpError statusCode:statusCode];
        return;
    }

    if (error != nil) {
        NSError *parseError = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 响应格式无效"
                                                       underlyingError:error];
        [self finishOperation:operation payload:nil error:parseError statusCode:statusCode];
        return;
    }

    if (responseObject == nil) {
        NSError *emptyError = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 返回了空响应"
                                                       underlyingError:nil];
        [self finishOperation:operation payload:nil error:emptyError statusCode:statusCode];
        return;
    }

    if (payload == nil) {
        NSError *parseError = [SpotifyAPIError parsingErrorWithMessage:@"网易云 API 响应格式无效"
                                                       underlyingError:nil];
        [self finishOperation:operation payload:nil error:parseError statusCode:statusCode];
        return;
    }

    if (!operation.allowBusinessErrors) {
        NSString *businessMessage = nil;
        NSInteger businessCode = [SpotifyAPIError businessErrorCodeFromPayload:payload
                                                                       message:&businessMessage];
        if (businessCode != 0) {
            NSError *businessError = [SpotifyAPIError businessErrorWithCode:businessCode
                                                                    message:businessMessage
                                                             httpStatusCode:statusCode];
            [self finishOperation:operation payload:nil error:businessError statusCode:statusCode];
            return;
        }
    }

    if (operation.shouldCacheOnSuccess) {
        [self storePayload:payload forCacheKey:operation.cacheKey];
    }

    [self finishOperation:operation payload:payload error:nil statusCode:statusCode];
}

- (BOOL)shouldRetryForNetworkError:(nullable NSError *)networkError
                        statusCode:(NSInteger)statusCode {
    if (networkError != nil) {
        if ([networkError.domain isEqualToString:NSURLErrorDomain]) {
            switch (networkError.code) {
                case NSURLErrorCancelled:
                case NSURLErrorBadURL:
                case NSURLErrorUnsupportedURL:
                    return NO;
                default:
                    return YES;
            }
        }
        return YES;
    }
    return statusCode >= 500 || statusCode == 429;
}

- (void)scheduleRetryForOperation:(SpotifyAPIInFlightOperation *)operation {
    NSTimeInterval delay = MAX(0.0, self.retryDelay) * pow(2.0, (double)(operation.attemptCount - 1));
    [self debugLogMethod:@"GET"
                    path:operation.path
                  status:[NSString stringWithFormat:@"RETRY(%.0fms)", delay * 1000.0]
              durationMs:[self elapsedMsSince:operation.startedAt]];

    dispatch_source_t timer =
        dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, self.stateQueue);
    dispatch_source_set_timer(
        timer,
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
        DISPATCH_TIME_FOREVER,
        (uint64_t)(0.01 * NSEC_PER_SEC));

    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(timer, ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (operation.retryTimer != nil) {
            dispatch_source_cancel(operation.retryTimer);
            operation.retryTimer = nil;
        }
        if (!self || operation.finished || operation.waiters.count == 0) {
            return;
        }
        [self startDataTaskForOperation:operation];
    });
    operation.retryTimer = timer;
    dispatch_resume(timer);
}

- (void)finishOperation:(SpotifyAPIInFlightOperation *)operation
                payload:(nullable NSDictionary<NSString *, id> *)payload
                  error:(nullable NSError *)error
             statusCode:(NSInteger)statusCode {
    if (operation.finished) {
        return;
    }
    operation.finished = YES;
    if (operation.retryTimer != nil) {
        dispatch_source_cancel(operation.retryTimer);
        operation.retryTimer = nil;
    }
    if (self.inFlightOperations[operation.requestKey] == operation) {
        [self.inFlightOperations removeObjectForKey:operation.requestKey];
    }

    NSArray<SpotifyAPIWaiter *> *waiters = [operation.waiters copy];
    [operation.waiters removeAllObjects];

    NSString *methodName = operation.method == SpotifyAPIHTTPMethodPOST ? @"POST" : @"GET";
    NSString *statusText = error != nil
        ? [NSString stringWithFormat:@"ERROR(%ld)", (long)error.code]
        : [NSString stringWithFormat:@"%ld", (long)statusCode];
    [self debugLogMethod:methodName
                    path:operation.path
                  status:statusText
              durationMs:[self elapsedMsSince:operation.startedAt]];

    BOOL sessionExpired = [SpotifyAPIError isSessionExpiredError:error];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (sessionExpired) {
            [[NSNotificationCenter defaultCenter]
                postNotificationName:SpotifyAPISessionExpiredNotification
                              object:self
                            userInfo:error ? @{@"error" : error} : nil];
        }
        for (SpotifyAPIWaiter *waiter in waiters) {
            if (!waiter.task.isCancelled) {
                waiter.completion(payload, error);
            }
        }
    });
}

#pragma mark - Cache & Cookies

- (NSString *)cacheKeyForPath:(NSString *)path
                   safeQuery:(NSDictionary<NSString *, id> *)safeQuery
                cookieHeader:(nullable NSString *)cookieHeader {
    NSMutableString *key = [NSMutableString stringWithString:path];
    if (safeQuery.count > 0) {
        NSArray<NSString *> *sortedKeys =
            [safeQuery.allKeys sortedArrayUsingSelector:@selector(compare:)];
        [key appendString:@"?"];
        for (NSUInteger i = 0; i < sortedKeys.count; i++) {
            NSString *queryKey = sortedKeys[i];
            if (i > 0) {
                [key appendString:@"&"];
            }
            [key appendFormat:@"%@=%@", queryKey, [safeQuery[queryKey] description] ?: @""];
        }
    }
    [key appendFormat:@"|auth=%lu", (unsigned long)cookieHeader.hash];
    return [key copy];
}

- (nullable NSDictionary<NSString *, id> *)cachedPayloadForKey:(NSString *)cacheKey {
    SpotifyAPICacheEntry *entry = [self.memoryCache objectForKey:cacheKey];
    if (entry == nil) {
        return nil;
    }
    NSTimeInterval age = [[NSDate date] timeIntervalSinceDate:entry.storedAt];
    if (age < 0.0 || age >= self.memoryCacheTTL) {
        [self.memoryCache removeObjectForKey:cacheKey];
        return nil;
    }
    return entry.payload;
}

- (void)storePayload:(NSDictionary<NSString *, id> *)payload
         forCacheKey:(NSString *)cacheKey {
    if (payload == nil || cacheKey.length == 0 || self.memoryCacheTTL <= 0.0) {
        return;
    }
    SpotifyAPICacheEntry *entry = [[SpotifyAPICacheEntry alloc] init];
    entry.payload = payload;
    entry.storedAt = [NSDate date];
    [self.memoryCache setObject:entry forKey:cacheKey];
}

- (void)setSessionCookie:(nullable NSString *)sessionCookie {
    if ((_sessionCookie == nil && sessionCookie == nil) ||
        [_sessionCookie isEqualToString:sessionCookie]) {
        return;
    }
    _sessionCookie = [sessionCookie copy];
    if (self.persistCookies) {
        [[SpotifyCredentialStore sharedStore] saveSessionCookie:_sessionCookie];
    }
    [self clearMemoryCache];
}

- (void)clearCookies {
    _sessionCookie = nil;
    if (self.persistCookies) {
        [[SpotifyCredentialStore sharedStore] saveSessionCookie:nil];
    }

    NSURL *baseURL = [NSURL URLWithString:self.baseURLString];
    NSString *host = baseURL.host.lowercaseString;
    NSMutableArray<NSHTTPCookieStorage *> *storages = [NSMutableArray array];
    if (self.sessionManager.session.configuration.HTTPCookieStorage != nil) {
        [storages addObject:self.sessionManager.session.configuration.HTTPCookieStorage];
    }
    NSHTTPCookieStorage *sharedStorage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
    if (sharedStorage != nil && ![storages containsObject:sharedStorage]) {
        [storages addObject:sharedStorage];
    }

    for (NSHTTPCookieStorage *storage in storages) {
        NSArray<NSHTTPCookie *> *cookies = [storage.cookies copy];
        for (NSHTTPCookie *cookie in cookies) {
            if (host.length == 0 ||
                [cookie.domain.lowercaseString containsString:host] ||
                [host containsString:cookie.domain.lowercaseString]) {
                [storage deleteCookie:cookie];
            }
        }
    }

    [self clearMemoryCache];
}

- (void)clearMemoryCache {
    [self.memoryCache removeAllObjects];
}

- (nullable NSString *)sanitizedCookieHeaderFromRawCookie:(nullable NSString *)rawCookie {
    if (rawCookie.length == 0) {
        return nil;
    }
    static NSSet<NSString *> *ignoredAttributes;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        ignoredAttributes = [NSSet setWithObjects:
            @"max-age", @"expires", @"path", @"domain", @"samesite",
            @"httponly", @"secure", @"priority", @"comment", @"version", nil];
    });
    NSArray<NSString *> *parts = [rawCookie componentsSeparatedByString:@";"];
    NSMutableArray<NSString *> *pairs = [NSMutableArray array];
    NSMutableSet<NSString *> *seenNames = [NSMutableSet set];
    for (NSString *rawPart in parts) {
        NSString *part = [rawPart stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (part.length == 0) {
            continue;
        }
        NSRange equalRange = [part rangeOfString:@"="];
        if (equalRange.location == NSNotFound || equalRange.location == 0) {
            continue;
        }
        NSString *name = [[part substringToIndex:equalRange.location]
            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (name.length == 0 || [ignoredAttributes containsObject:name.lowercaseString]) {
            continue;
        }
        NSString *value = [[part substringFromIndex:NSMaxRange(equalRange)]
            stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (value.length == 0 || [seenNames containsObject:name]) {
            continue;
        }
        [seenNames addObject:name];
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", name, value]];
    }
    return pairs.count > 0 ? [pairs componentsJoinedByString:@"; "] : nil;
}

#pragma mark - Debug Logging

- (long)elapsedMsSince:(CFAbsoluteTime)startedAt {
    if (startedAt <= 0.0) {
        return 0;
    }
    return (long)llround((CFAbsoluteTimeGetCurrent() - startedAt) * 1000.0);
}

- (void)debugLogMethod:(NSString *)method
                  path:(NSString *)path
                status:(NSString *)status
            durationMs:(long)durationMs {
#if DEBUG
    NSLog(@"[SpotifyAPI] %@ %@ -> %@ (%ldms)", method, path, status, durationMs);
#else
    (void)method;
    (void)path;
    (void)status;
    (void)durationMs;
#endif
}

@end
