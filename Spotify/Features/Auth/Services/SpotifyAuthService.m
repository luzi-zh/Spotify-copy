//
//  SpotifyAuthService.m
//  Spotify
//

#import "SpotifyAuthService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyAuthResult.h"
#import "SpotifyJSON.h"
#import "SpotifyLocalAccount.h"
#import "SpotifyLocalAccountStore.h"
#import <YYModel/YYModel.h>

@interface SpotifyRemoteAccountInfoDTO : NSObject <YYModel>
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy, nullable) NSString *userName;
@end

@implementation SpotifyRemoteAccountInfoDTO
+ (NSDictionary<NSString *, id> *)modelCustomPropertyMapper {
    return @{@"identifier" : @"id"};
}
@end

@interface SpotifyRemoteProfileDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *avatarUrl;
@property (nonatomic, copy, nullable) NSString *nickname;
@end

@implementation SpotifyRemoteProfileDTO
@end

@interface SpotifyRemoteLoginPayloadDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *cookie;
@property (nonatomic, strong, nullable) SpotifyRemoteAccountInfoDTO *account;
@property (nonatomic, strong, nullable) SpotifyRemoteProfileDTO *profile;
@end

@implementation SpotifyRemoteLoginPayloadDTO
@end

@interface SpotifyAuthService ()

@property (nonatomic, strong) SpotifyAPIClient *apiClient;
@property (nonatomic, strong) SpotifyLocalAccountStore *accountStore;
@property (nonatomic, strong) NSMutableArray<SpotifyAPITask *> *activeTasks;

- (NSDictionary<NSString *, id> *)bodyFromPayload:
    (NSDictionary<NSString *, id> *)payload;
- (nullable NSData *)imageDataFromDataURL:(nullable NSString *)dataURL;
- (nullable NSString *)currentCookie;
- (NSError *)errorWithMessage:(NSString *)message;
- (void)trackTask:(nullable SpotifyAPITask *)task;
- (void)untrackTask:(nullable SpotifyAPITask *)task;
- (void)completeLoginWithPayload:(NSDictionary<NSString *, id> *)payload
                    fallbackPhone:(nullable NSString *)phone
             fallbackDisplayName:(nullable NSString *)displayName
                      completion:(SpotifyAuthServiceCompletion)completion;

@end

@implementation SpotifyAuthService

- (instancetype)init {
    return [self initWithAPIClient:[SpotifyAPIClient sharedClient]
                 localAccountStore:[SpotifyLocalAccountStore sharedStore]];
}

- (instancetype)initWithAPIClient:(SpotifyAPIClient *)apiClient
                localAccountStore:(SpotifyLocalAccountStore *)accountStore {
    self = [super init];
    if (self) {
        _apiClient = apiClient ?: [SpotifyAPIClient sharedClient];
        _accountStore = accountStore ?: [SpotifyLocalAccountStore sharedStore];
        _activeTasks = [NSMutableArray array];
    }
    return self;
}

- (void)dealloc {
    [self cancel];
}

- (void)cancel {
    NSArray<SpotifyAPITask *> *tasks = [self.activeTasks copy];
    [self.activeTasks removeAllObjects];
    for (SpotifyAPITask *task in tasks) {
        [task cancel];
    }
}

- (void)trackTask:(nullable SpotifyAPITask *)task {
    if (task != nil) {
        [self.activeTasks addObject:task];
    }
}

- (void)untrackTask:(nullable SpotifyAPITask *)task {
    if (task != nil) {
        [self.activeTasks removeObject:task];
    }
}

- (void)sendCodeForPhone:(NSString *)phone
              completion:(void (^)(BOOL, NSError *))completion {
    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *task = nil;
    task = [self.apiClient
        POST:@"captcha/sent"
        body:@{@"phone" : phone ?: @"", @"ctcode" : @"86"}
  completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        [self untrackTask:task];
        if (error) {
            completion(NO, error);
            return;
        }
        NSDictionary<NSString *, id> *body = [self bodyFromPayload:response];
        BOOL success = YES;
        if (body[@"data"] != nil) {
            success = [SpotifyJSON boolForKey:@"data" inDictionary:body defaultValue:YES];
        } else if (response[@"data"] != nil) {
            success = [SpotifyJSON boolForKey:@"data" inDictionary:response defaultValue:YES];
        } else {
            NSInteger code = [SpotifyJSON integerForKey:@"code" inDictionary:body defaultValue:200];
            success = (code == 200);
        }
        completion(success, success ? nil : [self errorWithMessage:
            @"验证码发送失败，请稍后再试"]);
    }];
    [self trackTask:task];
}

- (void)verifyCode:(NSString *)captcha
          forPhone:(NSString *)phone
        completion:(void (^)(BOOL, NSError *))completion {
    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *task = nil;
    task = [self.apiClient
        POST:@"captcha/verify"
        body:@{@"phone" : phone ?: @"",
               @"captcha" : captcha ?: @"",
               @"ctcode" : @"86"}
  completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        [self untrackTask:task];
        if (error) {
            completion(NO, error);
            return;
        }
        NSDictionary<NSString *, id> *body = [self bodyFromPayload:response];
        BOOL verified = NO;
        if (body[@"data"] != nil) {
            verified = [SpotifyJSON boolForKey:@"data" inDictionary:body defaultValue:NO];
        } else if (response[@"data"] != nil) {
            verified = [SpotifyJSON boolForKey:@"data" inDictionary:response defaultValue:NO];
        } else {
            NSInteger code = [SpotifyJSON integerForKey:@"code" inDictionary:body defaultValue:0];
            verified = (code == 200);
        }
        completion(verified, verified ? nil : [self errorWithMessage:@"短信验证码错误或已过期"]);
    }];
    [self trackTask:task];
}

- (void)loginWithPhone:(NSString *)phone
                captcha:(NSString *)captcha
             completion:(SpotifyAuthServiceCompletion)completion {
    SpotifyLocalAccount *existing = [self.accountStore accountForPhone:phone];
    if (existing == nil) {
        completion(nil, [self errorWithMessage:@"该手机号尚未注册本地账号，请先切换到注册"]);
        return;
    }

    __weak typeof(self) weakSelf = self;
    [self verifyCode:captcha
            forPhone:phone
          completion:^(BOOL verified, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        if (!verified || error != nil) {
            completion(nil, error ?: [self errorWithMessage:@"短信验证码错误或已过期"]);
            return;
        }
        [self completeLocalLoginForPhone:phone completion:completion];
    }];
}

- (void)loginWithPhone:(NSString *)phone
               password:(NSString *)password
             completion:(SpotifyAuthServiceCompletion)completion {
    SpotifyLocalAccount *existing = [self.accountStore accountForPhone:phone];
    if (existing == nil) {
        completion(nil, [self errorWithMessage:@"该手机号尚未注册本地账号，请先切换到注册"]);
        return;
    }
    if (![self.accountStore verifyPassword:(password ?: @"") forPhone:phone]) {
        completion(nil, [self errorWithMessage:@"手机号或密码错误，请重试"]);
        return;
    }
    [self completeLocalLoginForPhone:phone completion:completion];
}

- (void)completeLocalLoginForPhone:(NSString *)phone
                        completion:(SpotifyAuthServiceCompletion)completion {
    NSError *storeError = nil;
    SpotifyLocalAccount *account =
        [self.accountStore recordLoginForPhone:phone error:&storeError];
    if (!account) {
        completion(nil, storeError ?: [self errorWithMessage:@"本地账号读取失败"]);
        return;
    }
    [self.apiClient clearCookies];
    completion([SpotifyAuthResult memberResultWithAccount:account.phone
                                              displayName:account.nickname],
               nil);
}

- (void)registerWithPhone:(NSString *)phone
                  captcha:(NSString *)captcha
                 password:(NSString *)password
                 nickname:(NSString *)nickname
               completion:(SpotifyAuthServiceCompletion)completion {
    if ([self.accountStore hasAccountForPhone:phone]) {
        completion(nil, [self errorWithMessage:@"该手机号已注册本地账号，请直接登录"]);
        return;
    }

    __weak typeof(self) weakSelf = self;
    [self verifyCode:captcha
            forPhone:phone
          completion:^(BOOL verified, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        if (!verified || error != nil) {
            completion(nil, error ?: [self errorWithMessage:@"短信验证码错误或已过期"]);
            return;
        }
        NSError *storeError = nil;
        SpotifyLocalAccount *account =
            [self.accountStore registerAccountWithPhone:phone
                                               nickname:nickname
                                               password:password
                                                  error:&storeError];
        if (!account) {
            completion(nil, storeError ?: [self errorWithMessage:@"本地账号注册失败"]);
            return;
        }
        [self.apiClient clearCookies];
        completion([SpotifyAuthResult memberResultWithAccount:account.phone
                                                  displayName:account.nickname],
                   nil);
    }];
}

- (void)logoutWithCompletion:(void (^)(NSError *))completion {
    [self.apiClient clearCookies];
    if (completion) {
        completion(nil);
    }
}

- (void)requestQRCodeWithCompletion:(SpotifyQRCodeRequestCompletion)completion {
    NSString *timestamp =
        [NSString stringWithFormat:@"%lld",
         (long long)([[NSDate date] timeIntervalSince1970] * 1000.0)];
    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *keyTask = nil;
    keyTask = [self.apiClient
        GET:@"login/qr/key"
      query:@{@"timestamp" : timestamp}
cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        [self untrackTask:keyTask];
        if (error) {
            completion(nil, nil, error);
            return;
        }
        NSDictionary<NSString *, id> *body = [self bodyFromPayload:response];
        NSDictionary<NSString *, id> *data =
            [SpotifyJSON dictionaryForKey:@"data" inDictionary:body] ?: body;
        NSString *key = [SpotifyJSON stringForKey:@"unikey" inDictionary:data];
        if (key.length == 0) {
            completion(nil, nil, [self errorWithMessage:@"无法生成网易云登录二维码"]);
            return;
        }

        NSString *createTimestamp =
            [NSString stringWithFormat:@"%lld",
             (long long)([[NSDate date] timeIntervalSince1970] * 1000.0)];
        __block SpotifyAPITask *createTask = nil;
        createTask = [self.apiClient
            GET:@"login/qr/create"
          query:@{@"key" : key,
                  @"qrimg" : @"true",
                  @"timestamp" : createTimestamp}
    cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
     completion:^(NSDictionary<NSString *, id> *createResponse,
                  NSError *createError) {
            __strong typeof(weakSelf) innerSelf = weakSelf;
            [innerSelf untrackTask:createTask];
            if (createError) {
                completion(nil, nil, createError);
                return;
            }
            NSDictionary<NSString *, id> *createBody =
                [innerSelf bodyFromPayload:createResponse];
            NSDictionary<NSString *, id> *createData =
                [SpotifyJSON dictionaryForKey:@"data" inDictionary:createBody] ?: createBody;
            NSString *dataURL = [SpotifyJSON stringForKey:@"qrimg" inDictionary:createData];
            NSData *imageData = [innerSelf imageDataFromDataURL:dataURL];
            if (imageData.length == 0) {
                completion(nil, nil,
                    [innerSelf errorWithMessage:@"网易云二维码图片解析失败"]);
                return;
            }
            completion(key, imageData, nil);
        }];
        [self trackTask:createTask];
    }];
    [self trackTask:keyTask];
}

- (void)checkQRCodeWithKey:(NSString *)key
                completion:(SpotifyQRCodeCheckCompletion)completion {
    NSString *timestamp =
        [NSString stringWithFormat:@"%lld",
         (long long)([[NSDate date] timeIntervalSince1970] * 1000.0)];
    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *task = nil;
    task = [self.apiClient
        GET:@"login/qr/check"
      query:@{@"key" : key ?: @"", @"timestamp" : timestamp}
cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
allowingBusinessErrors:YES
 completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        [self untrackTask:task];
        if (error) {
            completion(0, nil, error);
            return;
        }
        NSDictionary<NSString *, id> *body = [self bodyFromPayload:response];
        NSInteger status = [SpotifyJSON integerForKey:@"code" inDictionary:body defaultValue:0];
        if (status != 803) {
            completion(status, nil, nil);
            return;
        }
        [self completeLoginWithPayload:response
                         fallbackPhone:nil
                  fallbackDisplayName:nil
                           completion:^(SpotifyAuthResult *result,
                                        NSError *authError) {
            completion(803, result, authError);
        }];
    }];
    [self trackTask:task];
}

- (void)completeLoginWithPayload:(NSDictionary<NSString *, id> *)payload
                    fallbackPhone:(NSString *)phone
             fallbackDisplayName:(NSString *)displayName
                      completion:(SpotifyAuthServiceCompletion)completion {
    NSDictionary<NSString *, id> *body = [self bodyFromPayload:payload];
    SpotifyRemoteLoginPayloadDTO *payloadDTO =
        [SpotifyRemoteLoginPayloadDTO yy_modelWithDictionary:payload];
    SpotifyRemoteLoginPayloadDTO *bodyDTO =
        [SpotifyRemoteLoginPayloadDTO yy_modelWithDictionary:body];
    NSString *cookie = payloadDTO.cookie.length > 0 ? payloadDTO.cookie : bodyDTO.cookie;
    if (cookie.length > 0) {
        [self.apiClient setSessionCookie:cookie];
    }

    long long userID = bodyDTO.account.identifier;
    NSString *avatarURL = bodyDTO.profile.avatarUrl;
    NSString *resolvedName = bodyDTO.profile.nickname;
    if (resolvedName.length == 0) {
        resolvedName = displayName.length > 0 ? displayName : phone;
    }

    if (cookie.length > 0 && userID > 0) {
        completion([SpotifyAuthResult memberResultWithAccount:phone ?: @"网易云账号"
                                                  displayName:resolvedName
                                                 remoteUserID:userID
                                              avatarURLString:avatarURL
                                                       cookie:cookie],
                   nil);
        return;
    }

    __weak typeof(self) weakSelf = self;
    __block SpotifyAPITask *accountTask = nil;
    accountTask = [self.apiClient
        GET:@"user/account"
      query:nil
cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
 completion:^(NSDictionary<NSString *, id> *accountResponse,
              NSError *accountError) {
        __strong typeof(weakSelf) self = weakSelf;
        [self untrackTask:accountTask];
        NSDictionary<NSString *, id> *accountBody =
            [self bodyFromPayload:accountResponse ?: @{}];
        SpotifyRemoteLoginPayloadDTO *accountDTO =
            [SpotifyRemoteLoginPayloadDTO yy_modelWithDictionary:accountBody];
        long long resolvedUserID = accountDTO.account.identifier;
        NSString *resolvedCookie = cookie ?: [self currentCookie];
        NSString *resolvedAvatar = accountDTO.profile.avatarUrl ?: avatarURL;
        NSString *accountName = accountDTO.profile.nickname;
        if (accountName.length == 0) {
            accountName = resolvedName;
        }
        if (accountError || resolvedUserID == 0) {
            [self.apiClient clearCookies];
            completion(nil, accountError ?: [self errorWithMessage:
                @"网易云登录未返回有效账号"]);
            return;
        }
        completion([SpotifyAuthResult
            memberResultWithAccount:phone ?: accountDTO.account.userName
                       displayName:accountName
                      remoteUserID:resolvedUserID
                   avatarURLString:resolvedAvatar
                            cookie:resolvedCookie], nil);
    }];
    [self trackTask:accountTask];
}

- (NSDictionary<NSString *, id> *)bodyFromPayload:
    (NSDictionary<NSString *, id> *)payload {
    NSDictionary<NSString *, id> *body =
        [SpotifyJSON dictionaryForKey:@"body" inDictionary:payload];
    if (body != nil) {
        return body;
    }
    NSDictionary<NSString *, id> *data =
        [SpotifyJSON dictionaryForKey:@"data" inDictionary:payload];
    if (data != nil &&
        (payload[@"account"] == nil || payload[@"profile"] == nil)) {
        return data;
    }
    return payload ?: @{};
}

- (nullable NSData *)imageDataFromDataURL:(nullable NSString *)dataURL {
    if (![dataURL isKindOfClass:[NSString class]]) {
        return nil;
    }
    NSRange commaRange = [dataURL rangeOfString:@","];
    if (commaRange.location == NSNotFound) {
        return nil;
    }
    NSString *base64 =
        [dataURL substringFromIndex:NSMaxRange(commaRange)];
    return [[NSData alloc] initWithBase64EncodedString:base64
                                               options:
        NSDataBase64DecodingIgnoreUnknownCharacters];
}

- (nullable NSString *)currentCookie {
    return self.apiClient.sessionCookie;
}

- (NSError *)errorWithMessage:(NSString *)message {
    return [NSError errorWithDomain:@"SpotifyAuthServiceErrorDomain"
                               code:-1
                           userInfo:@{NSLocalizedDescriptionKey : message ?: @"认证失败"}];
}

@end
