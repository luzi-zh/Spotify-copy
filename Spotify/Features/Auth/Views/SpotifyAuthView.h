//
//  SpotifyAuthView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAuthFormView.h"
#import "SpotifyAuthModeSelector.h"
#import "SpotifyAuthRememberedAccountsView.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthView : UIView

@property (nonatomic, assign, readonly) SpotifyAuthMode mode;
@property (nonatomic, assign, readonly) SpotifyAuthLoginMethod loginMethod;
@property (nonatomic, strong, readonly) UIScrollView *scrollView;
@property (nonatomic, strong, readonly) SpotifyAuthRememberedAccountsView *rememberedAccountsView;
@property (nonatomic, strong, readonly) SpotifyAuthFormView *formView;
@property (nonatomic, copy, nullable) void (^modeChangedBlock)(SpotifyAuthMode mode);
@property (nonatomic, copy, nullable) void (^loginMethodChangedBlock)(SpotifyAuthLoginMethod method);
@property (nonatomic, copy, nullable) void (^submitBlock)(void);
@property (nonatomic, copy, nullable) void (^forgotPasswordBlock)(void);
@property (nonatomic, copy, nullable) void (^qrLoginBlock)(void);
@property (nonatomic, copy, nullable) void (^guestLoginBlock)(void);

- (void)setMode:(SpotifyAuthMode)mode animated:(BOOL)animated;
- (void)setLoginMethod:(SpotifyAuthLoginMethod)loginMethod animated:(BOOL)animated;
- (void)refreshRememberedAccountsVisibility;
- (void)showMessage:(NSString *)message isError:(BOOL)isError;
- (void)clearMessage;
- (void)setSubmitting:(BOOL)submitting;
- (void)playEntranceAnimation;

@end

NS_ASSUME_NONNULL_END
