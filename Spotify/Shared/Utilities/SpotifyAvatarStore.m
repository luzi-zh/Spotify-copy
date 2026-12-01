//
//  SpotifyAvatarStore.m
//  Spotify
//

#import "SpotifyAvatarStore.h"
#import <CommonCrypto/CommonDigest.h>

NSNotificationName const SpotifyAvatarDidChangeNotification =
    @"SpotifyAvatarDidChangeNotification";

static const CGFloat SpotifyAvatarMaxDimension = 360.0;

@interface SpotifyAvatarStore ()

@property (nonatomic, strong) NSURL *directoryURL;
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *memoryCache;

@end

@implementation SpotifyAvatarStore

+ (instancetype)sharedStore {
    static SpotifyAvatarStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSURL *appSupport = [[[NSFileManager defaultManager]
            URLsForDirectory:NSApplicationSupportDirectory
                   inDomains:NSUserDomainMask] firstObject];
        NSURL *directory =
            [appSupport URLByAppendingPathComponent:@"SpotifyAvatars" isDirectory:YES];
        store = [[self alloc] initWithDirectoryURL:directory];
    });
    return store;
}

- (instancetype)init {
    NSURL *appSupport = [[[NSFileManager defaultManager]
        URLsForDirectory:NSApplicationSupportDirectory
               inDomains:NSUserDomainMask] firstObject];
    NSURL *directory =
        [appSupport URLByAppendingPathComponent:@"SpotifyAvatars" isDirectory:YES];
    return [self initWithDirectoryURL:directory];
}

- (instancetype)initWithDirectoryURL:(NSURL *)directoryURL {
    self = [super init];
    if (self) {
        _directoryURL = directoryURL;
        _memoryCache = [[NSCache alloc] init];
        _memoryCache.countLimit = 24;
    }
    return self;
}

- (NSString *)storageKeyForAccount:(nullable NSString *)account {
    NSString *trimmed = [account
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return trimmed.length > 0 ? trimmed : @"default";
}

- (NSURL *)fileURLForAccount:(nullable NSString *)account {
    NSString *key = [self storageKeyForAccount:account];
    NSData *utf8 = [key dataUsingEncoding:NSUTF8StringEncoding];
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(utf8.bytes, (CC_LONG)utf8.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (NSInteger index = 0; index < CC_SHA256_DIGEST_LENGTH; index++) {
        [hex appendFormat:@"%02x", digest[index]];
    }
    NSString *filename = [hex stringByAppendingString:@".jpg"];
    return [self.directoryURL URLByAppendingPathComponent:filename isDirectory:NO];
}

+ (UIImage *)normalizedSquareAvatarFromImage:(UIImage *)image
                                maxDimension:(CGFloat)maxDimension {
    CGSize originalSize = image.size;
    if (originalSize.width <= 0.0 || originalSize.height <= 0.0) {
        return image;
    }
    CGFloat squareSide = MIN(originalSize.width, originalSize.height);
    CGFloat targetSide = maxDimension > 0.0 ? MIN(maxDimension, squareSide) : squareSide;
    CGRect cropRect = CGRectMake((originalSize.width - squareSide) / 2.0,
                                 (originalSize.height - squareSide) / 2.0,
                                 squareSide,
                                 squareSide);
    CGFloat scale = targetSide / squareSide;
    CGRect drawRect = CGRectMake(-cropRect.origin.x * scale,
                                 -cropRect.origin.y * scale,
                                 originalSize.width * scale,
                                 originalSize.height * scale);

    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = 1.0;
    format.opaque = YES;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(targetSide, targetSide)
                                               format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:drawRect];
    }];
}

- (nullable UIImage *)avatarImageForAccount:(nullable NSString *)account {
    NSString *key = [self storageKeyForAccount:account];
    UIImage *cached = [self.memoryCache objectForKey:key];
    if (cached != nil) {
        return cached;
    }
    NSURL *fileURL = [self fileURLForAccount:account];
    NSData *data = [NSData dataWithContentsOfURL:fileURL];
    if (data.length == 0) {
        return nil;
    }
    UIImage *image = [UIImage imageWithData:data];
    if (image != nil) {
        [self.memoryCache setObject:image forKey:key];
    }
    return image;
}

- (BOOL)saveAvatarImage:(UIImage *)image forAccount:(nullable NSString *)account {
    if (image == nil) {
        return NO;
    }
    UIImage *normalized = [[self class] normalizedSquareAvatarFromImage:image
                                                           maxDimension:SpotifyAvatarMaxDimension];
    NSData *jpegData = UIImageJPEGRepresentation(normalized, 0.86);
    if (jpegData.length == 0) {
        return NO;
    }
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSError *dirError = nil;
    if (![fileManager createDirectoryAtURL:self.directoryURL
               withIntermediateDirectories:YES
                                attributes:nil
                                     error:&dirError]) {
        return NO;
    }
    NSURL *fileURL = [self fileURLForAccount:account];
    NSError *writeError = nil;
    if (![jpegData writeToURL:fileURL
                      options:NSDataWritingAtomic
                        error:&writeError]) {
        return NO;
    }
    NSString *key = [self storageKeyForAccount:account];
    [self.memoryCache setObject:normalized forKey:key];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyAvatarDidChangeNotification
                      object:self];
    return YES;
}

- (void)removeAvatarImageForAccount:(nullable NSString *)account {
    NSString *key = [self storageKeyForAccount:account];
    [self.memoryCache removeObjectForKey:key];
    NSURL *fileURL = [self fileURLForAccount:account];
    [[NSFileManager defaultManager] removeItemAtURL:fileURL error:nil];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifyAvatarDidChangeNotification
                      object:self];
}

@end
