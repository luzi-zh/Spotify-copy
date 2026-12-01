//
//  SpotifyToastPresenter.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyToastPresenter : NSObject

+ (void)showMessage:(NSString *)message
             inView:(UIView *)view
             anchor:(UIView *)anchor;

@end

NS_ASSUME_NONNULL_END
