//
//  SpotifyNowPlayingViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyNowPlayingViewController : UIViewController

- (instancetype)initWithTracks:(NSArray<SpotifyTrack *> *)tracks
                    startIndex:(NSInteger)startIndex;

@end

NS_ASSUME_NONNULL_END
