//
//  SpotifyLocalAccountAuthTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyAPIClient.h"
#import "SpotifyAuthResult.h"
#import "SpotifyAuthService.h"
#import "SpotifyAuthView.h"
#import "SpotifyLocalAccount.h"
#import "SpotifyLocalAccountStore.h"

typedef void (^SpotifyAuthMockHandler)(NSURLRequest *request,
                                       void (^respond)(NSData * _Nullable data,
                                                       NSHTTPURLResponse * _Nullable response,
                                                       NSError * _Nullable error));

@interface SpotifyAuthMockURLProtocol : NSURLProtocol

@property (class, nonatomic, copy, nullable) SpotifyAuthMockHandler requestHandler;
@property (class, nonatomic, assign) NSInteger requestCount;
@property (class, nonatomic, strong) NSMutableArray<NSURLRequest *> *capturedRequests;
@property (class, nonatomic, strong) NSMutableArray<NSString *> *capturedBodies;

+ (void)reset;

@end

static SpotifyAuthMockHandler _authMockHandler = nil;
static NSInteger _authMockRequestCount = 0;
static NSMutableArray<NSURLRequest *> *_authMockCapturedRequests = nil;
static NSMutableArray<NSString *> *_authMockCapturedBodies = nil;

@implementation SpotifyAuthMockURLProtocol

+ (SpotifyAuthMockHandler)requestHandler {
    @synchronized (self) {
        return _authMockHandler;
    }
}

+ (void)setRequestHandler:(SpotifyAuthMockHandler)requestHandler {
    @synchronized (self) {
        _authMockHandler = [requestHandler copy];
    }
}

+ (NSInteger)requestCount {
    @synchronized (self) {
        return _authMockRequestCount;
    }
}

+ (void)setRequestCount:(NSInteger)requestCount {
    @synchronized (self) {
        _authMockRequestCount = requestCount;
    }
}

+ (NSMutableArray<NSURLRequest *> *)capturedRequests {
    @synchronized (self) {
        if (!_authMockCapturedRequests) {
            _authMockCapturedRequests = [NSMutableArray array];
        }
        return _authMockCapturedRequests;
    }
}

+ (void)setCapturedRequests:(NSMutableArray<NSURLRequest *> *)capturedRequests {
    @synchronized (self) {
        _authMockCapturedRequests = capturedRequests;
    }
}

+ (NSMutableArray<NSString *> *)capturedBodies {
    @synchronized (self) {
        if (!_authMockCapturedBodies) {
            _authMockCapturedBodies = [NSMutableArray array];
        }
        return _authMockCapturedBodies;
    }
}

+ (void)setCapturedBodies:(NSMutableArray<NSString *> *)capturedBodies {
    @synchronized (self) {
        _authMockCapturedBodies = capturedBodies;
    }
}

+ (void)reset {
    @synchronized (self) {
        _authMockHandler = nil;
        _authMockRequestCount = 0;
        _authMockCapturedRequests = [NSMutableArray array];
        _authMockCapturedBodies = [NSMutableArray array];
    }
}

+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    return YES;
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}

+ (NSString *)bodyStringForRequest:(NSURLRequest *)request {
    if (request.HTTPBody.length > 0) {
        return [[NSString alloc] initWithData:request.HTTPBody encoding:NSUTF8StringEncoding] ?: @"";
    }
    NSInputStream *stream = request.HTTPBodyStream;
    if (!stream) {
        return @"";
    }
    [stream open];
    NSMutableData *data = [NSMutableData data];
    uint8_t buffer[1024];
    while ([stream hasBytesAvailable]) {
        NSInteger bytesRead = [stream read:buffer maxLength:sizeof(buffer)];
        if (bytesRead <= 0) {
            break;
        }
        [data appendBytes:buffer length:(NSUInteger)bytesRead];
    }
    [stream close];
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}

- (void)startLoading {
    SpotifyAuthMockHandler handler = nil;
    NSString *bodyString = [[self class] bodyStringForRequest:self.request];
    @synchronized ([SpotifyAuthMockURLProtocol class]) {
        _authMockRequestCount += 1;
        if (!_authMockCapturedRequests) {
            _authMockCapturedRequests = [NSMutableArray array];
        }
        if (!_authMockCapturedBodies) {
            _authMockCapturedBodies = [NSMutableArray array];
        }
        [_authMockCapturedRequests addObject:[self.request copy]];
        [_authMockCapturedBodies addObject:bodyString];
        handler = _authMockHandler;
    }

    if (!handler) {
        NSError *error = [NSError errorWithDomain:NSURLErrorDomain
                                             code:NSURLErrorCannotConnectToHost
                                         userInfo:nil];
        [self.client URLProtocol:self didFailWithError:error];
        return;
    }

    handler(self.request, ^(NSData *data, NSHTTPURLResponse *response, NSError *error) {
        if (error) {
            [self.client URLProtocol:self didFailWithError:error];
            return;
        }
        if (response) {
            [self.client URLProtocol:self
                  didReceiveResponse:response
                  cacheStoragePolicy:NSURLCacheStorageNotAllowed];
        }
        if (data) {
            [self.client URLProtocol:self didLoadData:data];
        }
        [self.client URLProtocolDidFinishLoading:self];
    });
}

- (void)stopLoading {
}

@end

@interface SpotifyLocalAccountAuthTests : XCTestCase

@property (nonatomic, copy) NSString *suiteName;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) SpotifyLocalAccountStore *accountStore;
@property (nonatomic, strong) SpotifyAPIClient *apiClient;
@property (nonatomic, strong) SpotifyAuthService *authService;

@end

@implementation SpotifyLocalAccountAuthTests

- (void)setUp {
    [super setUp];
    [SpotifyAuthMockURLProtocol reset];
    self.suiteName =
        [NSString stringWithFormat:@"SpotifyLocalAccountAuthTests.%@", NSUUID.UUID.UUIDString];
    self.defaults = [[NSUserDefaults alloc] initWithSuiteName:self.suiteName];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.accountStore = [[SpotifyLocalAccountStore alloc] initWithUserDefaults:self.defaults];

    NSURLSessionConfiguration *config =
        [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.protocolClasses = @[[SpotifyAuthMockURLProtocol class]];
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    self.apiClient = [[SpotifyAPIClient alloc] initWithBaseURLString:@"https://mock.local"
                                                              session:session
                                                       persistCookies:NO];
    self.authService = [[SpotifyAuthService alloc] initWithAPIClient:self.apiClient
                                                   localAccountStore:self.accountStore];
}

- (void)tearDown {
    [self.authService cancel];
    [SpotifyAuthMockURLProtocol reset];
    [self.defaults removePersistentDomainForName:self.suiteName];
    self.authService = nil;
    self.apiClient = nil;
    self.accountStore = nil;
    self.defaults = nil;
    self.suiteName = nil;
    [super tearDown];
}

- (NSData *)JSONData:(id)object {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

- (NSHTTPURLResponse *)responseWithURL:(NSURL *)URL statusCode:(NSInteger)statusCode {
    return [[NSHTTPURLResponse alloc] initWithURL:URL
                                       statusCode:statusCode
                                      HTTPVersion:@"HTTP/1.1"
                                     headerFields:@{@"Content-Type" : @"application/json"}];
}

- (void)test_localAccountStore_registerPersistsSaltedHashAndLastUsedPhone {
    NSError *error = nil;
    SpotifyLocalAccount *created =
        [self.accountStore registerAccountWithPhone:@"13800138000"
                                           nickname:@"本地歌迷"
                                           password:@"secret123"
                                              error:&error];
    XCTAssertNil(error);
    XCTAssertNotNil(created);
    XCTAssertEqualObjects(created.phone, @"13800138000");
    XCTAssertEqualObjects(created.nickname, @"本地歌迷");
    XCTAssertTrue(created.passwordSalt.length > 0);
    XCTAssertTrue(created.passwordHash.length > 0);
    XCTAssertNotEqualObjects(created.passwordHash, @"secret123");
    XCTAssertEqualObjects(created.maskedPhone, @"138****8000");
    XCTAssertEqualObjects(self.accountStore.lastUsedPhone, @"13800138000");

    SpotifyLocalAccountStore *reloaded =
        [[SpotifyLocalAccountStore alloc] initWithUserDefaults:self.defaults];
    XCTAssertEqual(reloaded.accounts.count, 1);
    XCTAssertEqualObjects(reloaded.lastUsedPhone, @"13800138000");
    XCTAssertTrue([reloaded verifyPassword:@"secret123" forPhone:@"13800138000"]);
    XCTAssertFalse([reloaded verifyPassword:@"wrongpass" forPhone:@"13800138000"]);
}

- (void)test_localAccountStore_duplicatePhoneRejected {
    NSError *firstError = nil;
    SpotifyLocalAccount *first =
        [self.accountStore registerAccountWithPhone:@"13800138000"
                                           nickname:@"一号"
                                           password:@"secret123"
                                              error:&firstError];
    XCTAssertNotNil(first);
    XCTAssertNil(firstError);

    NSError *dupError = nil;
    SpotifyLocalAccount *duplicate =
        [self.accountStore registerAccountWithPhone:@"13800138000"
                                           nickname:@"二号"
                                           password:@"secret456"
                                              error:&dupError];
    XCTAssertNil(duplicate);
    XCTAssertNotNil(dupError);
    XCTAssertEqual(self.accountStore.accounts.count, 1);
}

- (void)test_localAccountStore_recordLoginUpdatesOrderingAndRejectsUnknown {
    [self.accountStore registerAccountWithPhone:@"13800138001"
                                       nickname:@"账号A"
                                       password:@"secret123"
                                          error:nil];
    [NSThread sleepForTimeInterval:0.01];
    [self.accountStore registerAccountWithPhone:@"13800138002"
                                       nickname:@"账号B"
                                       password:@"secret123"
                                          error:nil];
    XCTAssertEqualObjects(self.accountStore.accounts.firstObject.phone, @"13800138002");
    XCTAssertEqualObjects(self.accountStore.lastUsedPhone, @"13800138002");

    [NSThread sleepForTimeInterval:0.01];
    NSError *loginError = nil;
    SpotifyLocalAccount *loggedIn =
        [self.accountStore recordLoginForPhone:@"13800138001" error:&loginError];
    XCTAssertNil(loginError);
    XCTAssertNotNil(loggedIn);
    XCTAssertEqualObjects(self.accountStore.accounts.firstObject.phone, @"13800138001");
    XCTAssertEqualObjects(self.accountStore.lastUsedPhone, @"13800138001");

    NSError *missingError = nil;
    SpotifyLocalAccount *missing =
        [self.accountStore recordLoginForPhone:@"13999999999" error:&missingError];
    XCTAssertNil(missing);
    XCTAssertNotNil(missingError);
}

- (void)test_localAccountStore_updateNicknameAndRemoveAccount {
    [self.accountStore registerAccountWithPhone:@"13800138001"
                                       nickname:@"旧昵称"
                                       password:@"secret123"
                                          error:nil];
    [NSThread sleepForTimeInterval:0.01];
    [self.accountStore registerAccountWithPhone:@"13800138002"
                                       nickname:@"另一个"
                                       password:@"secret123"
                                          error:nil];

    XCTAssertTrue([self.accountStore updateNickname:@"新昵称" forPhone:@"13800138001"]);
    SpotifyLocalAccountStore *reloaded =
        [[SpotifyLocalAccountStore alloc] initWithUserDefaults:self.defaults];
    XCTAssertEqualObjects([reloaded accountForPhone:@"13800138001"].nickname, @"新昵称");

    XCTAssertTrue([reloaded removeAccountForPhone:@"13800138002"]);
    XCTAssertEqual(reloaded.accounts.count, 1);
    XCTAssertEqualObjects(reloaded.lastUsedPhone, @"13800138001");
}

- (void)test_authService_sendCodePostsToCaptchaSent {
    SpotifyAuthMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                                  void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        NSData *data = [self JSONData:@{@"code" : @200, @"data" : @YES}];
        respond(data, [self responseWithURL:request.URL statusCode:200], nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"sendCode"];
    [self.authService sendCodeForPhone:@"13800138000"
                            completion:^(BOOL success, NSError *error) {
        XCTAssertTrue(success);
        XCTAssertNil(error);
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 1);
    NSURLRequest *captured = SpotifyAuthMockURLProtocol.capturedRequests.firstObject;
    NSString *body = SpotifyAuthMockURLProtocol.capturedBodies.firstObject;
    XCTAssertEqualObjects(captured.HTTPMethod, @"POST");
    XCTAssertEqualObjects(captured.URL.path, @"/captcha/sent");
    XCTAssertTrue([body containsString:@"phone=13800138000"]);
    XCTAssertTrue([body containsString:@"ctcode=86"]);
}

- (void)test_authService_registerVerifiesCaptchaAndCreatesLocalAccountWithoutRemoteID {
    SpotifyAuthMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                                  void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        NSData *data = [self JSONData:@{@"code" : @200, @"data" : @YES}];
        respond(data, [self responseWithURL:request.URL statusCode:200], nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"register"];
    [self.authService registerWithPhone:@"13800138000"
                                captcha:@"1234"
                               password:@"pass1234"
                               nickname:@"本地用户"
                             completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(error);
        XCTAssertNotNil(result);
        XCTAssertFalse(result.isGuest);
        XCTAssertEqual(result.remoteUserID, 0);
        XCTAssertNil(result.cookie);
        XCTAssertEqualObjects(result.account, @"13800138000");
        XCTAssertEqualObjects(result.displayName, @"本地用户");
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 1);
    NSURLRequest *captured = SpotifyAuthMockURLProtocol.capturedRequests.firstObject;
    NSString *body = SpotifyAuthMockURLProtocol.capturedBodies.firstObject;
    XCTAssertEqualObjects(captured.URL.path, @"/captcha/verify");
    XCTAssertTrue([body containsString:@"phone=13800138000"]);
    XCTAssertTrue([body containsString:@"captcha=1234"]);
    XCTAssertTrue([self.accountStore hasAccountForPhone:@"13800138000"]);
}

- (void)test_authService_registerWithInvalidCaptchaDoesNotCreateAccount {
    SpotifyAuthMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                                  void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        NSData *data = [self JSONData:@{@"code" : @503, @"message" : @"验证码错误"}];
        respond(data, [self responseWithURL:request.URL statusCode:200], nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"registerFail"];
    [self.authService registerWithPhone:@"13800138000"
                                captcha:@"0000"
                               password:@"pass1234"
                               nickname:@"本地用户"
                             completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(result);
        XCTAssertNotNil(error);
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(self.accountStore.accounts.count, 0);
}

- (void)test_authService_loginUnregisteredPhoneFailsWithoutNetworkRequest {
    XCTestExpectation *exp = [self expectationWithDescription:@"unregisteredLogin"];
    [self.authService loginWithPhone:@"13800138000"
                             captcha:@"1234"
                          completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(result);
        XCTAssertNotNil(error);
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 0);
}

- (void)test_authService_loginRegisteredPhoneVerifiesCaptchaAndReturnsRememberedNickname {
    [self.accountStore registerAccountWithPhone:@"13800138000"
                                       nickname:@"记忆昵称"
                                       password:@"secret123"
                                          error:nil];

    SpotifyAuthMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                                  void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        NSData *data = [self JSONData:@{@"code" : @200, @"data" : @YES}];
        respond(data, [self responseWithURL:request.URL statusCode:200], nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"login"];
    [self.authService loginWithPhone:@"13800138000"
                             captcha:@"5678"
                          completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(error);
        XCTAssertNotNil(result);
        XCTAssertFalse(result.isGuest);
        XCTAssertEqual(result.remoteUserID, 0);
        XCTAssertNil(result.cookie);
        XCTAssertEqualObjects(result.account, @"13800138000");
        XCTAssertEqualObjects(result.displayName, @"记忆昵称");
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 1);
    NSURLRequest *captured = SpotifyAuthMockURLProtocol.capturedRequests.firstObject;
    XCTAssertEqualObjects(captured.URL.path, @"/captcha/verify");
}

- (void)test_authService_logoutClearsCookieLocallyWithoutNetworkRequest {
    [self.apiClient setSessionCookie:@"MUSIC_U=test-cookie"];
    XCTAssertEqualObjects(self.apiClient.sessionCookie, @"MUSIC_U=test-cookie");

    XCTestExpectation *exp = [self expectationWithDescription:@"logout"];
    [self.authService logoutWithCompletion:^(NSError *error) {
        XCTAssertNil(error);
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertNil(self.apiClient.sessionCookie);
    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 0);
}

- (void)test_authService_loginWithPassword_succeedsForRegisteredAccountWithoutNetworkRequest {
    [self.accountStore registerAccountWithPhone:@"13800138000"
                                       nickname:@"密码用户"
                                       password:@"secret123"
                                          error:nil];

    XCTestExpectation *exp = [self expectationWithDescription:@"passwordLogin"];
    [self.authService loginWithPhone:@"13800138000"
                            password:@"secret123"
                          completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(error);
        XCTAssertNotNil(result);
        XCTAssertFalse(result.isGuest);
        XCTAssertEqualObjects(result.account, @"13800138000");
        XCTAssertEqualObjects(result.displayName, @"密码用户");
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:3.0];

    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 0);
}

- (void)test_authService_loginWithPassword_wrongPasswordAndUnregisteredPhoneFail {
    [self.accountStore registerAccountWithPhone:@"13800138000"
                                       nickname:@"密码用户"
                                       password:@"secret123"
                                          error:nil];

    XCTestExpectation *wrongPassExp = [self expectationWithDescription:@"wrongPassword"];
    [self.authService loginWithPhone:@"13800138000"
                            password:@"wrongpass"
                          completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(result);
        XCTAssertNotNil(error);
        XCTAssertTrue([error.localizedDescription containsString:@"密码错误"]);
        [wrongPassExp fulfill];
    }];

    XCTestExpectation *missingExp = [self expectationWithDescription:@"missingPhone"];
    [self.authService loginWithPhone:@"13999999999"
                            password:@"secret123"
                          completion:^(SpotifyAuthResult *result, NSError *error) {
        XCTAssertNil(result);
        XCTAssertNotNil(error);
        XCTAssertTrue([error.localizedDescription containsString:@"尚未注册"]);
        [missingExp fulfill];
    }];

    [self waitForExpectations:@[wrongPassExp, missingExp] timeout:3.0];
    XCTAssertEqual(SpotifyAuthMockURLProtocol.requestCount, 0);
}

- (void)test_authView_defaultLoginMethodIsPassword_andTogglesToCodeCleanly {
    SpotifyAuthView *authView = [[SpotifyAuthView alloc] initWithFrame:CGRectMake(0.0, 0.0, 390.0, 844.0)];
    [authView layoutIfNeeded];

    XCTAssertEqual(authView.mode, SpotifyAuthModeLogin);
    XCTAssertEqual(authView.loginMethod, SpotifyAuthLoginMethodPassword);
    XCTAssertFalse(authView.formView.accountField.isHidden);
    XCTAssertFalse(authView.formView.passwordField.isHidden);
    XCTAssertTrue(authView.formView.codeField.isHidden);
    XCTAssertTrue(authView.formView.nicknameField.isHidden);

    [authView setLoginMethod:SpotifyAuthLoginMethodCode animated:NO];
    [authView layoutIfNeeded];

    XCTAssertEqual(authView.loginMethod, SpotifyAuthLoginMethodCode);
    XCTAssertFalse(authView.formView.codeField.isHidden);
    XCTAssertTrue(authView.formView.passwordField.isHidden);

    [authView setMode:SpotifyAuthModeRegister animated:NO];
    [authView layoutIfNeeded];

    XCTAssertFalse(authView.formView.nicknameField.isHidden);
    XCTAssertFalse(authView.formView.codeField.isHidden);
    XCTAssertFalse(authView.formView.passwordField.isHidden);
    XCTAssertFalse(authView.formView.confirmPasswordField.isHidden);
}

- (void)test_authView_keyboardShowAndFieldSwitch_shiftsScrollOffsetAboveKeyboard {
    UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0.0, 0.0, 390.0, 844.0)];
    SpotifyAuthView *authView = [[SpotifyAuthView alloc] initWithFrame:window.bounds];
    [window addSubview:authView];
    [window makeKeyAndVisible];
    [authView setMode:SpotifyAuthModeRegister animated:NO];
    [authView layoutIfNeeded];

    UITextField *confirmField = authView.formView.confirmPasswordField.textField;
    [[NSNotificationCenter defaultCenter]
        postNotificationName:UITextFieldTextDidBeginEditingNotification
                      object:confirmField];

    CGRect keyboardEndFrame = CGRectMake(0.0, 508.0, 390.0, 336.0);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:UIKeyboardWillChangeFrameNotification
                      object:nil
                    userInfo:@{
                        UIKeyboardFrameEndUserInfoKey : [NSValue valueWithCGRect:keyboardEndFrame],
                        UIKeyboardAnimationDurationUserInfoKey : @0.0,
                        UIKeyboardAnimationCurveUserInfoKey : @(UIViewAnimationCurveEaseInOut)
                    }];

    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];

    CGRect fieldInWindow = [confirmField convertRect:confirmField.bounds toView:window];
    XCTAssertGreaterThan(authView.scrollView.contentOffset.y, 0.0);
    XCTAssertLessThanOrEqual(CGRectGetMaxY(fieldInWindow), CGRectGetMinY(keyboardEndFrame));

    [[NSNotificationCenter defaultCenter]
        postNotificationName:UIKeyboardWillHideNotification
                      object:nil
                    userInfo:@{
                        UIKeyboardAnimationDurationUserInfoKey : @0.0,
                        UIKeyboardAnimationCurveUserInfoKey : @(UIViewAnimationCurveEaseInOut)
                    }];

    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    XCTAssertEqualWithAccuracy(authView.scrollView.contentInset.bottom, 0.0, 0.5);

    authView.hidden = YES;
    [authView removeFromSuperview];
}

@end
