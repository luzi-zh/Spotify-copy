//
//  SpotifyImageLoaderTests.m
//  SpotifyTests
//

#import <XCTest/XCTest.h>
#import "SpotifyImageLoader.h"

@interface SpotifyImageLoader (SpotifyTesting)

- (NSString *)normalizedURLString:(NSString *)URLString;

@end

typedef void (^SpotifyImageMockURLHandler)(
    NSURLRequest *request,
    void (^respond)(NSData * _Nullable data,
                    NSHTTPURLResponse * _Nullable response,
                    NSError * _Nullable error));

@interface SpotifyImageLoaderMockURLProtocol : NSURLProtocol

@property (class, nonatomic, copy, nullable) SpotifyImageMockURLHandler requestHandler;
@property (class, nonatomic, assign) NSInteger requestCount;

+ (void)reset;

@end

static SpotifyImageMockURLHandler _imageMockRequestHandler = nil;
static NSInteger _imageMockRequestCount = 0;

@implementation SpotifyImageLoaderMockURLProtocol

+ (SpotifyImageMockURLHandler)requestHandler {
    @synchronized (self) {
        return _imageMockRequestHandler;
    }
}

+ (void)setRequestHandler:(SpotifyImageMockURLHandler)requestHandler {
    @synchronized (self) {
        _imageMockRequestHandler = [requestHandler copy];
    }
}

+ (NSInteger)requestCount {
    @synchronized (self) {
        return _imageMockRequestCount;
    }
}

+ (void)setRequestCount:(NSInteger)requestCount {
    @synchronized (self) {
        _imageMockRequestCount = requestCount;
    }
}

+ (void)reset {
    @synchronized (self) {
        _imageMockRequestHandler = nil;
        _imageMockRequestCount = 0;
    }
}

+ (BOOL)canInitWithRequest:(NSURLRequest *)request {
    return YES;
}

+ (NSURLRequest *)canonicalRequestForRequest:(NSURLRequest *)request {
    return request;
}

- (void)startLoading {
    @synchronized ([self class]) {
        _imageMockRequestCount += 1;
    }
    SpotifyImageMockURLHandler handler = [self class].requestHandler;
    if (!handler) {
        [self.client URLProtocol:self
                didFailWithError:[NSError errorWithDomain:NSURLErrorDomain
                                                     code:NSURLErrorBadURL
                                                 userInfo:nil]];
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

@interface SpotifyImageLoaderTests : XCTestCase

@property (nonatomic, strong) SpotifyImageLoader *loader;

@end

@implementation SpotifyImageLoaderTests

- (void)setUp {
    [super setUp];
    [SpotifyImageLoaderMockURLProtocol reset];
    NSURLSessionConfiguration *config =
        [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.protocolClasses = @[[SpotifyImageLoaderMockURLProtocol class]];
    self.loader = [[SpotifyImageLoader alloc] initWithSessionConfiguration:config];
}

- (void)tearDown {
    [SpotifyImageLoaderMockURLProtocol reset];
    self.loader = nil;
    [super tearDown];
}

- (NSData *)samplePNGData {
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(4.0, 4.0)];
    return [renderer PNGDataWithActions:^(UIGraphicsImageRendererContext *context) {
        [UIColor.systemGreenColor setFill];
        [context fillRect:CGRectMake(0.0, 0.0, 4.0, 4.0)];
    }];
}

- (void)test_normalizedURLString_upgradesSchemeAndAppendsNetEaseSizeParam {
    XCTAssertEqualObjects(
        [self.loader normalizedURLString:@"  http://p1.music.126.net/abc.jpg  "],
        @"https://p1.music.126.net/abc.jpg?param=400y400");
    XCTAssertEqualObjects(
        [self.loader normalizedURLString:@"http://p2.music.126.net/abc.jpg?param=200y200"],
        @"https://p2.music.126.net/abc.jpg?param=200y200");
    XCTAssertEqualObjects([self.loader normalizedURLString:@"   "], @"");
}

- (void)test_concurrentRequestsForSameURL_deduplicateNetworkAndUseMemoryCache {
    NSData *pngData = [self samplePNGData];
    SpotifyImageLoaderMockURLProtocol.requestHandler =
        ^(NSURLRequest *request,
          void (^respond)(NSData * _Nullable, NSHTTPURLResponse * _Nullable, NSError * _Nullable)) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)),
                       dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:request.URL
                                                                      statusCode:200
                                                                     HTTPVersion:@"HTTP/1.1"
                                                                    headerFields:nil];
            respond(pngData, response, nil);
        });
    };

    NSString *urlString = @"http://p1.music.126.net/cover.jpg";
    XCTestExpectation *exp1 = [self expectationWithDescription:@"caller 1"];
    XCTestExpectation *exp2 = [self expectationWithDescription:@"caller 2"];
    XCTestExpectation *exp3 = [self expectationWithDescription:@"caller 3"];

    __block UIImage *img1 = nil;
    __block UIImage *img2 = nil;
    __block UIImage *img3 = nil;
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        XCTAssertTrue([NSThread isMainThread]);
        img1 = image;
        [exp1 fulfill];
    }];
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        XCTAssertTrue([NSThread isMainThread]);
        img2 = image;
        [exp2 fulfill];
    }];
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        XCTAssertTrue([NSThread isMainThread]);
        img3 = image;
        [exp3 fulfill];
    }];

    [self waitForExpectations:@[exp1, exp2, exp3] timeout:2.0];
    XCTAssertNotNil(img1);
    XCTAssertNotNil(img2);
    XCTAssertNotNil(img3);
    XCTAssertEqual(SpotifyImageLoaderMockURLProtocol.requestCount, 1);

    // Subsequent call should be served from NSCache without firing a second HTTP request.
    __block UIImage *cachedImage = nil;
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        cachedImage = image;
    }];
    XCTAssertNotNil(cachedImage);
    XCTAssertEqual(SpotifyImageLoaderMockURLProtocol.requestCount, 1);
}

- (void)test_non2xxStatus_returnsNilAndDoesNotCache {
    NSData *pngData = [self samplePNGData];
    SpotifyImageLoaderMockURLProtocol.requestHandler =
        ^(NSURLRequest *request,
          void (^respond)(NSData * _Nullable, NSHTTPURLResponse * _Nullable, NSError * _Nullable)) {
        NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:request.URL
                                                                  statusCode:404
                                                                 HTTPVersion:@"HTTP/1.1"
                                                                headerFields:nil];
        respond(pngData, response, nil);
    };

    NSString *urlString = @"https://example.com/missing.png";
    XCTestExpectation *exp = [self expectationWithDescription:@"404 response"];
    __block UIImage *resultImage = [UIImage new];
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        resultImage = image;
        [exp fulfill];
    }];
    [self waitForExpectations:@[exp] timeout:2.0];
    XCTAssertNil(resultImage);
    XCTAssertEqual(SpotifyImageLoaderMockURLProtocol.requestCount, 1);

    // Next attempt should still hit network since 404 was not cached.
    XCTestExpectation *exp2 = [self expectationWithDescription:@"second 404 response"];
    [self.loader loadImageForURLString:urlString completion:^(UIImage *image) {
        XCTAssertNil(image);
        [exp2 fulfill];
    }];
    [self waitForExpectations:@[exp2] timeout:2.0];
    XCTAssertEqual(SpotifyImageLoaderMockURLProtocol.requestCount, 2);
}

@end
