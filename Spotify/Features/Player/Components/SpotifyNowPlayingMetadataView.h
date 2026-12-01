//
//  SpotifyNowPlayingMetadataView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyNowPlayingMetadataView : UIView

@property (nonatomic, copy, nullable) void (^likeBlock)(void);

- (void)updateTrack:(SpotifyTrack *)track;
- (void)updateLiked:(BOOL)liked;
- (void)updateTrialPreview:(BOOL)isTrial duration:(NSTimeInterval)duration;

@end

NS_ASSUME_NONNULL_END
