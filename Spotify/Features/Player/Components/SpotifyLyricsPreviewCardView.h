//
//  SpotifyLyricsPreviewCardView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class SpotifyLyrics;

/// Interactive card showing a live multi-line lyrics preview inside the Now Playing scroll view.
@interface SpotifyLyricsPreviewCardView : UIControl

@property (nonatomic, copy, nullable) void (^openLyricsBlock)(void);

- (void)updatePaletteIndex:(NSInteger)paletteIndex;
- (void)showLoading;
- (void)showLyrics:(SpotifyLyrics *)lyrics
   activeLineIndex:(NSInteger)activeLineIndex
          animated:(BOOL)animated;
- (void)showStatusMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
