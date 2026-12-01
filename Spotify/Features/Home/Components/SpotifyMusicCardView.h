//
//  SpotifyMusicCardView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyMusicCardView : UIControl

@property (nonatomic, strong, readonly) SpotifyTrack *track;

- (instancetype)initWithTrack:(SpotifyTrack *)track;

@end

NS_ASSUME_NONNULL_END
