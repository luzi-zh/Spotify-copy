//
//  SpotifyAvatarStore.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifyAvatarDidChangeNotification;

@interface SpotifyAvatarStore : NSObject

+ (instancetype)sharedStore;
- (instancetype)initWithDirectoryURL:(NSURL *)directoryURL;

- (nullable UIImage *)avatarImageForAccount:(nullable NSString *)account;
- (BOOL)saveAvatarImage:(UIImage *)image forAccount:(nullable NSString *)account;
- (void)removeAvatarImageForAccount:(nullable NSString *)account;

+ (UIImage *)normalizedSquareAvatarFromImage:(UIImage *)image
                                maxDimension:(CGFloat)maxDimension;

@end

NS_ASSUME_NONNULL_END
