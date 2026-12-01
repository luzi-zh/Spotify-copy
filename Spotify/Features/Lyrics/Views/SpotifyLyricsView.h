//
//  SpotifyLyricsView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyLyrics.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyricsView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^previousBlock)(void);
@property (nonatomic, copy, nullable) void (^playBlock)(void);
@property (nonatomic, copy, nullable) void (^nextBlock)(void);
@property (nonatomic, copy, nullable) void (^retryBlock)(void);
@property (nonatomic, copy, nullable) void (^lineSelectedBlock)(NSTimeInterval timestamp);

- (void)updateTrack:(SpotifyTrack *)track animated:(BOOL)animated;
- (void)showLoadingWithMessage:(NSString *)message;
- (void)showLyrics:(SpotifyLyrics *)lyrics forTrack:(SpotifyTrack *)track;
- (void)showEmptyStateWithTitle:(NSString *)title
                        message:(NSString *)message
                    allowsRetry:(BOOL)allowsRetry;
- (void)updateActiveLine:(NSInteger)lineIndex animated:(BOOL)animated;
- (void)updatePlaying:(BOOL)playing;
- (void)updateProgress:(CGFloat)progress;

@end

NS_ASSUME_NONNULL_END
