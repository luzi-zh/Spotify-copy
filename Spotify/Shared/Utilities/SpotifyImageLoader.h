//
//  SpotifyImageLoader.h
//  Spotify
//

#import <UIKit/UIKit.h>

@class SDWebImageManager;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyImageLoader : NSObject

@property (nonatomic, strong, readonly) SDWebImageManager *imageManager;

+ (instancetype)sharedLoader;

- (instancetype)initWithSessionConfiguration:(NSURLSessionConfiguration *)configuration;

+ (nullable NSURL *)normalizedURLFromString:(nullable NSString *)URLString;
- (NSString *)normalizedURLString:(NSString *)URLString;

- (void)loadImageForURLString:(NSString *)URLString
                   completion:(void (^)(UIImage * _Nullable image))completion;
- (void)clearCache;

@end

NS_ASSUME_NONNULL_END
