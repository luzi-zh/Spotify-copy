//
//  SpotifyAuthHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAuthModeSelector.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthHeaderView : UIStackView

- (void)setRegisterMode:(BOOL)registerMode;
- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod;

@end

NS_ASSUME_NONNULL_END
