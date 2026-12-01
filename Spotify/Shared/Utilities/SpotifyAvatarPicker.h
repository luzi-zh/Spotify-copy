//
//  SpotifyAvatarPicker.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAvatarPicker : NSObject

- (void)presentFromViewController:(UIViewController *)viewController
                hasCustomAvatar:(BOOL)hasCustomAvatar
                     completion:(void (^)(UIImage * _Nullable selectedImage,
                                          BOOL didRemove))completion;

@end

NS_ASSUME_NONNULL_END
