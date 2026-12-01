//
//  SpotifyMiniPlayerView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyMiniPlayerView : UIControl

@property (nonatomic, strong, nullable) SpotifyTrack *track;
@property (nonatomic, copy, nullable) void (^openPlayerBlock)(void);
@property (nonatomic, copy, nullable) void (^playToggledBlock)(void);
@property (nonatomic, copy, nullable) void (^likeToggledBlock)(void);

- (void)configureWithTrack:(SpotifyTrack *)track;
- (void)setPlaying:(BOOL)playing;
- (void)setLiked:(BOOL)liked;
- (void)setTrialPreview:(BOOL)isTrial;
- (void)setPlaybackProgress:(CGFloat)progress;

@end

NS_ASSUME_NONNULL_END
