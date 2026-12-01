//
//  SpotifyLyricsHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyricsHeaderView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);

@end

NS_ASSUME_NONNULL_END
