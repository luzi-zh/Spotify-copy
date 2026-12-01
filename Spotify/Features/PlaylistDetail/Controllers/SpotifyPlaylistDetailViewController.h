//
//  SpotifyPlaylistDetailViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPlaylistDetailViewController : UIViewController

- (instancetype)initWithCollection:(SpotifyTrack *)collection;

@end

NS_ASSUME_NONNULL_END
