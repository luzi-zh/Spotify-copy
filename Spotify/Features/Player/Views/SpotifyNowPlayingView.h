//
//  SpotifyNowPlayingView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyLyrics;

@interface SpotifyNowPlayingView : UIView

@property (nonatomic, assign, readonly) BOOL canBeginDismissGesture;
@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^moreBlock)(void);
@property (nonatomic, copy, nullable) void (^playBlock)(void);
@property (nonatomic, copy, nullable) void (^previousBlock)(void);
@property (nonatomic, copy, nullable) void (^nextBlock)(void);
@property (nonatomic, copy, nullable) void (^shuffleBlock)(void);
@property (nonatomic, copy, nullable) void (^repeatBlock)(void);
@property (nonatomic, copy, nullable) void (^likeBlock)(void);
@property (nonatomic, copy, nullable) void (^progressBlock)(CGFloat progress);
@property (nonatomic, copy, nullable) void (^shareBlock)(void);
@property (nonatomic, copy, nullable) void (^queueBlock)(void);
@property (nonatomic, copy, nullable) void (^lyricsBlock)(void);

- (void)updateTrack:(SpotifyTrack *)track animated:(BOOL)animated;
- (void)updatePlaying:(BOOL)playing;
- (void)updateShuffleEnabled:(BOOL)enabled;
- (void)updateRepeatMode:(NSInteger)repeatMode;
- (void)updateLiked:(BOOL)liked;
- (void)updateTrialPreview:(BOOL)isTrial duration:(NSTimeInterval)duration;
- (void)updateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration;
- (void)showLyricsLoading;
- (void)updateLyrics:(SpotifyLyrics *)lyrics
     activeLineIndex:(NSInteger)activeLineIndex
            animated:(BOOL)animated;
- (void)showLyricsStatusMessage:(NSString *)message;
- (void)setShareEnabled:(BOOL)enabled;
- (nullable UIImage *)currentArtworkImage;
- (void)showMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
