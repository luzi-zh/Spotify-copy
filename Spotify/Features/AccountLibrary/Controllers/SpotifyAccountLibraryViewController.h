//
//  SpotifyAccountLibraryViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAccountLibraryView.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountLibraryViewController : UIViewController

@property (nonatomic, copy, nullable) void (^loginRequestedBlock)(void);

- (instancetype)initWithMode:(SpotifyAccountLibraryMode)mode;

@end

NS_ASSUME_NONNULL_END
