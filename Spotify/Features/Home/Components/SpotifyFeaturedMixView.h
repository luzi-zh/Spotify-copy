//
//  SpotifyFeaturedMixView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyFeaturedMixView : UIControl

@property (nonatomic, strong, readonly, nullable) SpotifyTrack *track;

- (instancetype)initWithTrack:(nullable SpotifyTrack *)track;
- (void)configureWithTrack:(nullable SpotifyTrack *)track;

@end

NS_ASSUME_NONNULL_END
