//
//  SpotifyPlaybackTransportView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyPlaybackManager.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPlaybackTransportView : UIView

@property (nonatomic, assign, readonly, getter=isScrubbing) BOOL scrubbing;
@property (nonatomic, copy, nullable) void (^playBlock)(void);
@property (nonatomic, copy, nullable) void (^previousBlock)(void);
@property (nonatomic, copy, nullable) void (^nextBlock)(void);
@property (nonatomic, copy, nullable) void (^shuffleBlock)(void);
@property (nonatomic, copy, nullable) void (^repeatBlock)(void);
@property (nonatomic, copy, nullable) void (^progressBlock)(CGFloat progress);
@property (nonatomic, copy, nullable) void (^shareBlock)(void);
@property (nonatomic, copy, nullable) void (^queueBlock)(void);

- (void)updatePlaying:(BOOL)playing;
- (void)updateShuffleEnabled:(BOOL)enabled;
- (void)updateRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode;
- (void)updateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration;
- (void)setShareEnabled:(BOOL)enabled;
- (void)resetScrubbing;

@end

NS_ASSUME_NONNULL_END
