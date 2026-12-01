//
//  SpotifyLyricsPlaybackBarView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyricsPlaybackBarView : UIView

@property (nonatomic, copy, nullable) void (^previousBlock)(void);
@property (nonatomic, copy, nullable) void (^playBlock)(void);
@property (nonatomic, copy, nullable) void (^nextBlock)(void);

- (void)updateTrack:(SpotifyTrack *)track;
- (void)updatePlaying:(BOOL)playing;
- (void)updateProgress:(CGFloat)progress;

@end

NS_ASSUME_NONNULL_END
