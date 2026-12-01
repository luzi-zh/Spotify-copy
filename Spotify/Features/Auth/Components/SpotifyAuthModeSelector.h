//
//  SpotifyAuthModeSelector.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAuthMode) {
    SpotifyAuthModeLogin = 0,
    SpotifyAuthModeRegister = 1
};

typedef NS_ENUM(NSInteger, SpotifyAuthLoginMethod) {
    SpotifyAuthLoginMethodPassword = 0,
    SpotifyAuthLoginMethodCode = 1
};

@interface SpotifyAuthModeSelector : UIView

@property (nonatomic, assign, readonly) SpotifyAuthMode mode;
@property (nonatomic, copy, nullable) void (^modeChangedBlock)(SpotifyAuthMode mode);

- (void)setMode:(SpotifyAuthMode)mode;

@end

NS_ASSUME_NONNULL_END
