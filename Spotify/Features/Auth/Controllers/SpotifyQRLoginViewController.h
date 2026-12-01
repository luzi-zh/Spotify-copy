//
//  SpotifyQRLoginViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>

@class SpotifyAuthResult;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyQRLoginViewController : UIViewController

- (instancetype)initWithCompletion:
    (void (^)(SpotifyAuthResult * _Nullable result))completion;

@end

NS_ASSUME_NONNULL_END
