//
//  SpotifyAuthViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAuthResult.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthViewController : UIViewController

- (instancetype)initWithCompletion:(void (^)(SpotifyAuthResult *result))completion;

@end

NS_ASSUME_NONNULL_END
