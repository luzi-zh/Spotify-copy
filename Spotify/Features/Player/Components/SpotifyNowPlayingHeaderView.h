//
//  SpotifyNowPlayingHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyNowPlayingHeaderView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^moreBlock)(void);

@end

NS_ASSUME_NONNULL_END
