//
//  SpotifyPlayButton.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPlayButton : UIControl

@property (nonatomic, assign, getter=isPlaying) BOOL playing;

- (instancetype)initWithDiameter:(CGFloat)diameter;
- (void)setPlaying:(BOOL)playing animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
