//
//  SpotifyImageLoader.m
//  Spotify
//

#import "SpotifyImageLoader.h"
#import <SDWebImage/SDWebImage.h>

@interface SpotifyImageLoader ()

@property (nonatomic, strong, readwrite) SDWebImageManager *imageManager;
@property (nonatomic, strong) SDImageCache *imageCache;
@property (nonatomic, copy, nullable) NSString *isolatedDiskCacheDirectory;

@end

@implementation SpotifyImageLoader

+ (instancetype)sharedLoader {
    static SpotifyImageLoader *loader;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        loader = [[self alloc] init];
    });
    return loader;
}

- (instancetype)init {
    NSURLSessionConfiguration *configuration =
        [NSURLSessionConfiguration defaultSessionConfiguration];
    configuration.timeoutIntervalForRequest = 12.0;
    configuration.requestCachePolicy = NSURLRequestUseProtocolCachePolicy;
    return [self initWithSessionConfiguration:configuration
                                    namespace:@"com.spotify.imageloader"
                           diskCacheDirectory:nil
                             isolatedDiskPath:nil];
}

- (instancetype)initWithSessionConfiguration:(NSURLSessionConfiguration *)configuration {
    NSString *tempDirectory = [NSTemporaryDirectory()
        stringByAppendingPathComponent:
            [NSString stringWithFormat:@"com.spotify.imageloader.%@",
                                       NSUUID.UUID.UUIDString]];
    return [self initWithSessionConfiguration:configuration
                                    namespace:@"test"
                           diskCacheDirectory:tempDirectory
                             isolatedDiskPath:tempDirectory];
}

- (instancetype)initWithSessionConfiguration:(NSURLSessionConfiguration *)configuration
                                    namespace:(NSString *)cacheNamespace
                           diskCacheDirectory:(nullable NSString *)diskCacheDirectory
                             isolatedDiskPath:(nullable NSString *)isolatedDiskPath {
    self = [super init];
    if (self) {
        SDImageCacheConfig *cacheConfig = [SDImageCacheConfig defaultCacheConfig];
        cacheConfig.maxMemoryCount = 120;
        cacheConfig.maxMemoryCost = 40 * 1024 * 1024;
        cacheConfig.shouldUseWeakMemoryCache = NO;

        _isolatedDiskCacheDirectory = [isolatedDiskPath copy];
        _imageCache = [[SDImageCache alloc] initWithNamespace:cacheNamespace
                                           diskCacheDirectory:diskCacheDirectory
                                                       config:cacheConfig];

        SDWebImageDownloaderConfig *downloaderConfig =
            [SDWebImageDownloaderConfig defaultDownloaderConfig];
        downloaderConfig.downloadTimeout = 12.0;
        downloaderConfig.sessionConfiguration = configuration;

        SDWebImageDownloader *downloader =
            [[SDWebImageDownloader alloc] initWithConfig:downloaderConfig];
        _imageManager = [[SDWebImageManager alloc] initWithCache:_imageCache
                                                          loader:downloader];
    }
    return self;
}

- (void)dealloc {
    if (self.isolatedDiskCacheDirectory.length > 0) {
        [[NSFileManager defaultManager] removeItemAtPath:self.isolatedDiskCacheDirectory
                                                   error:nil];
    }
}

- (void)loadImageForURLString:(NSString *)URLString
                   completion:(void (^)(UIImage * _Nullable image))completion {
    if (completion == nil) {
        return;
    }
    NSURL *URL = [[self class] normalizedURLFromString:URLString];
    if (URL == nil) {
        completion(nil);
        return;
    }

    NSString *cacheKey = [self.imageManager cacheKeyForURL:URL];
    UIImage *cachedImage = [self.imageCache imageFromMemoryCacheForKey:cacheKey];
    if (cachedImage != nil) {
        completion(cachedImage);
        return;
    }

    [self.imageManager loadImageWithURL:URL
                                options:SDWebImageRetryFailed
                               progress:nil
                              completed:^(UIImage * _Nullable image,
                                          NSData * _Nullable data,
                                          NSError * _Nullable error,
                                          SDImageCacheType cacheType,
                                          BOOL finished,
                                          NSURL * _Nullable imageURL) {
        (void)data;
        (void)cacheType;
        (void)imageURL;
        if (!finished) {
            return;
        }
        completion(error == nil ? image : nil);
    }];
}

- (void)clearCache {
    [self.imageCache clearMemory];
    [self.imageCache clearDiskOnCompletion:nil];
}

+ (nullable NSURL *)normalizedURLFromString:(nullable NSString *)URLString {
    if (![URLString isKindOfClass:[NSString class]]) {
        return nil;
    }
    NSString *normalized = [self normalizedURLStringFromRawString:URLString];
    if (normalized.length == 0) {
        return nil;
    }
    return [NSURL URLWithString:normalized];
}

- (NSString *)normalizedURLString:(NSString *)URLString {
    return [[self class] normalizedURLStringFromRawString:URLString];
}

+ (NSString *)normalizedURLStringFromRawString:(nullable NSString *)URLString {
    if (![URLString isKindOfClass:[NSString class]]) {
        return @"";
    }
    NSString *value = [URLString
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (value.length == 0) {
        return @"";
    }

    NSURLComponents *components = [NSURLComponents componentsWithString:value];
    if (components == nil) {
        return value;
    }
    if ([components.scheme.lowercaseString isEqualToString:@"http"]) {
        components.scheme = @"https";
    }
    if ([components.host hasSuffix:@"music.126.net"] &&
        components.query.length == 0) {
        components.query = @"param=400y400";
    }
    return components.URL.absoluteString ?: value;
}

@end
