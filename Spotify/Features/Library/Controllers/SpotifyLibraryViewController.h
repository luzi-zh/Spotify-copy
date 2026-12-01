//
//  SpotifyLibraryViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyLibraryView.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLibraryViewController : UIViewController

@property (nonatomic, strong, readonly) SpotifyLibraryView *contentView;
@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);

@end

NS_ASSUME_NONNULL_END
