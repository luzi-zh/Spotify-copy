//
//  SpotifyAPIClientTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyAPIClient.h"
#import "SpotifyAPIError.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyPage.h"

typedef void (^SpotifyMockURLProtocolHandler)(NSURLRequest *request,
                                              void (^respond)(NSData * _Nullable data,
                                                              NSHTTPURLResponse * _Nullable response,
                                                              NSError * _Nullable error));

@interface SpotifyMockURLProtocol : NSURLProtocol


@property (class, nonatomic, copy, nullable) SpotifyMockURLProtocolHandler requestHandler;
@property (class, nonatomic, assign) NSInteger requestCount;
@property (class, nonatomic, strong) NSMutableArray<NSURLRequest *> *capturedRequests;

+ (void)reset;

@end

static SpotifyMockURLProtocolHandler _mockRequestHandler = nil;
static NSInteger _mockRequestCount = 0;
static NSMutableArray<NSURLRequest *> *_mockCapturedRequests = nil;

@implementation SpotifyMockURLProtocol

+ (SpotifyMockURLProtocolHandler)requestHandler {
    @synchronized (self) {
        return _mockRequestHandler;
    }
}

+ (void)setRequestHandler:(SpotifyMockURLProtocolHandler)requestHandler {
    @synchronized (self) {
        _mockRequestHandler = [requestHandler copy];
    }
}

+ (NSInteger)requestCount {
    @synchronized (self) {
        return _mockRequestCount;
    }
}

+ (void)setRequestCount:(NSInteger)requestCount {
    @synchronized (self) {
        _mockRequestCount = requestCount;
    }
}

+ (NSMutableArray<NSURLRequest *> *)capturedRequests {
    @synchronized (self) {
        if (!_mockCapturedRequests) {
            _mockCapturedRequests = [NSMutableArray array];
        }
        return _mockCapturedRequests;
    }
}

+ (void)setCapturedRequests:(NSMutableArray<NSURLRequest *> *)capturedRequests {
    @synchronized (self) {
        _mockCapturedRequests = capturedRequests;
    }
}

+ (void)reset {
    @synchronized (self) {
        _mockRequestHandler = nil;
        _mockRequestCount = 0;
        _mockCapturedRequests = [NSMutableArray array];
    }
}

+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    return YES;
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}

- (void)startLoading {
    SpotifyMockURLProtocolHandler handler = nil;
    @synchronized ([SpotifyMockURLProtocol class]) {
        _mockRequestCount += 1;
        if (!_mockCapturedRequests) {
            _mockCapturedRequests = [NSMutableArray array];
        }
        [_mockCapturedRequests addObject:[self.request copy]];
        handler = _mockRequestHandler;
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

@interface SpotifyAPIClientTests : XCTestCase

@property (nonatomic, strong) SpotifyAPIClient *client;

@end

@implementation SpotifyAPIClientTests

- (void)setUp {
    [super setUp];
    [SpotifyMockURLProtocol reset];
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.protocolClasses = @[[SpotifyMockURLProtocol class]];
    NSURLSession *session = [NSURLSession sessionWithConfiguration:config];
    self.client = [[SpotifyAPIClient alloc] initWithBaseURLString:@"https://api.example.com"
                                                          session:session
                                                   persistCookies:NO];
    self.client.retryDelay = 0.02;
    self.client.memoryCacheTTL = 300.0;
}

- (void)tearDown {
    [self.client clearCookies];
    self.client = nil;
    [SpotifyMockURLProtocol reset];
    [super tearDown];
}

- (NSData *)jsonData:(NSDictionary *)object {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

- (NSHTTPURLResponse *)responseForRequest:(NSURLRequest *)request statusCode:(NSInteger)statusCode {
    return [[NSHTTPURLResponse alloc] initWithURL:request.URL
                                       statusCode:statusCode
                                      HTTPVersion:@"HTTP/1.1"
                                     headerFields:@{@"Content-Type" : @"application/json"}];
}

- (NSString *)bodyStringFromRequest:(NSURLRequest *)request {
    if (request.HTTPBody.length > 0) {
        return [[NSString alloc] initWithData:request.HTTPBody encoding:NSUTF8StringEncoding];
    }
    if (request.HTTPBodyStream != nil) {
        NSInputStream *stream = request.HTTPBodyStream;
        [stream open];
        NSMutableData *data = [NSMutableData data];
        uint8_t buffer[1024];
        while (stream.hasBytesAvailable) {
            NSInteger read = [stream read:buffer maxLength:sizeof(buffer)];
            if (read <= 0) {
                break;
            }
            [data appendBytes:buffer length:(NSUInteger)read];
        }
        [stream close];
        return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    return @"";
}

#pragma mark - POST & Sensitive Parameters

- (void)test_POSTAndCookie_neverPutSensitiveParamsInURL {
    [self.client setSessionCookie:@"MUSIC_U=secret_cookie_value"];

    __block NSString *capturedMethod = nil;
    __block NSString *capturedURL = nil;
    __block NSString *capturedCookieHeader = nil;
    __block NSString *capturedBody = nil;

    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        capturedMethod = request.HTTPMethod;
        capturedURL = request.URL.absoluteString;
        capturedCookieHeader = [request valueForHTTPHeaderField:@"Cookie"];
        capturedBody = [self bodyStringFromRequest:request];
        respond([self jsonData:@{@"code" : @200, @"ok" : @YES}],
                [self responseForRequest:request statusCode:200],
                nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"POST completes"];
    [self.client POST:@"register/cellphone"
                 body:@{@"phone" : @"13800138000",
                        @"captcha" : @"998877",
                        @"password" : @"SuperSecret123!"}
           completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"ok"], @YES);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];

    XCTAssertEqualObjects(capturedMethod, @"POST");
    XCTAssertFalse([capturedURL containsString:@"SuperSecret123"]);
    XCTAssertFalse([capturedURL containsString:@"998877"]);
    XCTAssertFalse([capturedURL containsString:@"MUSIC_U"]);
    XCTAssertFalse([capturedURL containsString:@"password"]);
    XCTAssertFalse([capturedURL containsString:@"captcha"]);
    XCTAssertFalse([capturedURL containsString:@"cookie"]);
    XCTAssertEqualObjects(capturedCookieHeader, @"MUSIC_U=secret_cookie_value");
    XCTAssertTrue([capturedBody containsString:@"captcha=998877"]);
    XCTAssertTrue([capturedBody containsString:@"password=SuperSecret123"]);
}

- (void)test_GET_stripsSensitiveQueryParamsAndMovesCookieToHeader {
    __block NSString *capturedURL = nil;
    __block NSString *capturedCookieHeader = nil;

    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        capturedURL = request.URL.absoluteString;
        capturedCookieHeader = [request valueForHTTPHeaderField:@"Cookie"];
        respond([self jsonData:@{@"code" : @200}],
                [self responseForRequest:request statusCode:200],
                nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"GET completes"];
    [self.client GET:@"user/account"
               query:@{@"uid" : @42,
                       @"password" : @"leakme",
                       @"captcha" : @"1234",
                       @"cookie" : @"MUSIC_U=explicit"}
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];

    XCTAssertTrue([capturedURL containsString:@"uid=42"]);
    XCTAssertFalse([capturedURL containsString:@"leakme"]);
    XCTAssertFalse([capturedURL containsString:@"1234"]);
    XCTAssertFalse([capturedURL containsString:@"MUSIC_U"]);
    XCTAssertEqualObjects(capturedCookieHeader, @"MUSIC_U=explicit");
}

- (void)test_cookieSanitization_stripsSetCookieAttributesAndDisablesJarHandling {
    [self.client setSessionCookie:
        @"MUSIC_U=vip_token; Max-Age=2592000; Expires=Thu, 01 Jan 2099 00:00:00 GMT; Path=/; HTTPOnly; __csrf=abc"];

    __block NSString *capturedCookieHeader = nil;
    __block BOOL capturedShouldHandleCookies = YES;

    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        capturedCookieHeader = [request valueForHTTPHeaderField:@"Cookie"];
        capturedShouldHandleCookies = request.HTTPShouldHandleCookies;
        respond([self jsonData:@{@"code" : @200}],
                [self responseForRequest:request statusCode:200],
                nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"sanitized cookie"];
    [self.client GET:@"song/url/v1"
               query:@{@"id" : @186016}
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];

    XCTAssertEqualObjects(capturedCookieHeader, @"MUSIC_U=vip_token; __csrf=abc");
    XCTAssertFalse(capturedShouldHandleCookies);
}

#pragma mark - Memory Cache & Pull-to-Refresh Bypass

- (void)test_memoryCache_servesWithinTTL_andReloadBypassesCache {
    __block NSInteger counter = 0;
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        counter += 1;
        respond([self jsonData:@{@"code" : @200, @"version" : @(counter)}],
                [self responseForRequest:request statusCode:200],
                nil);
    };

    XCTestExpectation *first = [self expectationWithDescription:@"first fetch"];
    [self.client GET:@"top/playlist"
               query:@{@"limit" : @10}
         cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"version"], @1);
        [first fulfill];
    }];
    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 1);

    XCTestExpectation *cached = [self expectationWithDescription:@"cached fetch"];
    [self.client GET:@"top/playlist"
               query:@{@"limit" : @10}
         cachePolicy:SpotifyAPICachePolicyMemoryThenNetwork
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"version"], @1);
        [cached fulfill];
    }];
    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 1);

    XCTestExpectation *refreshed = [self expectationWithDescription:@"reload bypasses cache"];
    [self.client GET:@"top/playlist"
               query:@{@"limit" : @10}
         cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"version"], @2);
        [refreshed fulfill];
    }];
    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 2);
}

#pragma mark - In-Flight Deduplication & Cancellation

- (void)test_inFlightDeduplication_sendsOnlyOneNetworkRequest {
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)),
                       dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            respond([self jsonData:@{@"code" : @200, @"value" : @"shared"}],
                    [self responseForRequest:request statusCode:200],
                    nil);
        });
    };

    XCTestExpectation *exp1 = [self expectationWithDescription:@"caller 1"];
    XCTestExpectation *exp2 = [self expectationWithDescription:@"caller 2"];

    [self.client GET:@"top/artists"
               query:@{@"limit" : @16, @"offset" : @0}
         cachePolicy:SpotifyAPICachePolicyUseProtocol
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"value"], @"shared");
        [exp1 fulfill];
    }];

    [self.client GET:@"top/artists"
               query:@{@"offset" : @0, @"limit" : @16}
         cachePolicy:SpotifyAPICachePolicyUseProtocol
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"value"], @"shared");
        [exp2 fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 1);
}

- (void)test_cancelTask_neverInvokesCancelledCallback_whilePeerStillCompletes {
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.06 * NSEC_PER_SEC)),
                       dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            respond([self jsonData:@{@"code" : @200, @"ok" : @YES}],
                    [self responseForRequest:request statusCode:200],
                    nil);
        });
    };

    __block BOOL cancelledCallbackInvoked = NO;
    XCTestExpectation *peerExp = [self expectationWithDescription:@"peer completes"];

    SpotifyAPITask *cancelledTask =
        [self.client GET:@"dj/hot"
                   query:@{@"limit" : @6}
             cachePolicy:SpotifyAPICachePolicyUseProtocol
              completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        cancelledCallbackInvoked = YES;
    }];

    [self.client GET:@"dj/hot"
               query:@{@"limit" : @6}
         cachePolicy:SpotifyAPICachePolicyUseProtocol
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"ok"], @YES);
        [peerExp fulfill];
    }];

    [cancelledTask cancel];
    XCTAssertTrue(cancelledTask.isCancelled);

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertFalse(cancelledCallbackInvoked);
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 1);
}

#pragma mark - Unified Errors (Offline & body.code)

- (void)test_offlineError_returnsUnifiedNetworkError {
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        NSError *offline = [NSError errorWithDomain:NSURLErrorDomain
                                               code:NSURLErrorNotConnectedToInternet
                                           userInfo:nil];
        respond(nil, nil, offline);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"offline error"];
    [self.client GET:@"top/playlist"
               query:nil
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(response);
        XCTAssertNotNil(error);
        XCTAssertEqual([SpotifyAPIError kindForError:error], SpotifyAPIErrorKindNetwork);
        XCTAssertTrue([error.localizedDescription containsString:@"无网络连接"]);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
}

- (void)test_nestedBodyCodeError_isParsedAsBusinessError {
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        respond([self jsonData:@{
            @"code" : @200,
            @"body" : @{@"code" : @(-462), @"message" : @"需要验证"}
        }],
                [self responseForRequest:request statusCode:200],
                nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"body.code error"];
    [self.client POST:@"login/cellphone"
                 body:@{@"phone" : @"13800138000", @"captcha" : @"1234"}
           completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(response);
        XCTAssertNotNil(error);
        XCTAssertEqual([SpotifyAPIError kindForError:error], SpotifyAPIErrorKindBusiness);
        XCTAssertEqual(error.code, -462);
        XCTAssertTrue([error.localizedDescription containsString:@"安全验证"]);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
}

#pragma mark - GET Single Backoff Retry & POST No Retry

- (void)test_GET_retriesOnceOnTransientErrorAndSucceeds {
    __block NSInteger attempt = 0;
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        attempt += 1;
        if (attempt == 1) {
            respond([self jsonData:@{@"code" : @500}],
                    [self responseForRequest:request statusCode:500],
                    nil);
        } else {
            respond([self jsonData:@{@"code" : @200, @"recovered" : @YES}],
                    [self responseForRequest:request statusCode:200],
                    nil);
        }
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"GET retry succeeds"];
    [self.client GET:@"album/new"
               query:@{@"limit" : @5}
          completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(error);
        XCTAssertEqualObjects(response[@"recovered"], @YES);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 2);
}

- (void)test_POST_doesNotRetryOnServerError {
    SpotifyMockURLProtocol.requestHandler = ^(NSURLRequest *request,
                                              void (^respond)(NSData *, NSHTTPURLResponse *, NSError *)) {
        respond([self jsonData:@{@"code" : @500}],
                [self responseForRequest:request statusCode:500],
                nil);
    };

    XCTestExpectation *exp = [self expectationWithDescription:@"POST fails without retry"];
    [self.client POST:@"artist/sub"
                 body:@{@"id" : @123, @"t" : @1}
           completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        XCTAssertNil(response);
        XCTAssertNotNil(error);
        [exp fulfill];
    }];

    [self waitForExpectationsWithTimeout:2.0 handler:nil];
    XCTAssertEqual(SpotifyMockURLProtocol.requestCount, 1);
}

#pragma mark - JSON Helpers & Pagination Model

- (void)test_JSONHelpers_filterInvalidElementsAndCoerceSafely {
    NSDictionary *payload = @{
        @"items" : @[
            @{@"name" : @"Valid"},
            NSNull.null,
            @"not-a-dict",
            @123,
            @{@"name" : @"AlsoValid"}
        ],
        @"count" : @"42",
        @"more" : @"true",
        @"nullField" : NSNull.null
    };

    NSArray<NSDictionary<NSString *, id> *> *dicts =
        [SpotifyJSON dictionaryArrayForKey:@"items" inDictionary:payload];
    XCTAssertEqual(dicts.count, 2);
    XCTAssertEqualObjects(dicts[0][@"name"], @"Valid");
    XCTAssertEqualObjects(dicts[1][@"name"], @"AlsoValid");
    XCTAssertEqual([SpotifyJSON integerForKey:@"count" inDictionary:payload defaultValue:0], 42);
    XCTAssertTrue([SpotifyJSON boolForKey:@"more" inDictionary:payload defaultValue:NO]);
    XCTAssertNil([SpotifyJSON stringForKey:@"nullField" inDictionary:payload]);
    XCTAssertEqualObjects([SpotifyJSON dictionaryArrayForKey:@"nullField" inDictionary:payload], @[]);
}

- (void)test_SpotifyPage_computesNextOffsetAndMetadata {
    SpotifyPage<NSString *> *page =
        [[SpotifyPage alloc] initWithItems:@[@"a", @"b", @"c"]
                                    offset:20
                                     total:50
                                   hasMore:YES];
    XCTAssertEqual(page.items.count, 3);
    XCTAssertEqual(page.offset, 20);
    XCTAssertEqual(page.total, 50);
    XCTAssertTrue(page.hasMore);
    XCTAssertEqual(page.nextOffset, 23);

    SpotifyPage *empty = [SpotifyPage emptyPage];
    XCTAssertEqual(empty.items.count, 0);
    XCTAssertFalse(empty.hasMore);
    XCTAssertEqual(empty.nextOffset, 0);
}

@end
