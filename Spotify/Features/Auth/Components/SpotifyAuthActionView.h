//
//  SpotifyAuthActionView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAuthModeSelector.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthActionView : UIStackView

@property (nonatomic, strong, readonly) UIButton *submitButton;
@property (nonatomic, copy, nullable) void (^submitBlock)(void);
@property (nonatomic, copy, nullable) void (^footerBlock)(void);
@property (nonatomic, copy, nullable) void (^forgotPasswordBlock)(void);
@property (nonatomic, copy, nullable) void (^qrLoginBlock)(void);
@property (nonatomic, copy, nullable) void (^guestLoginBlock)(void);

- (void)setRegisterMode:(BOOL)registerMode;
- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod;
- (void)showMessage:(NSString *)message isError:(BOOL)isError;
- (void)clearMessage;
- (void)setSubmitting:(BOOL)submitting registerMode:(BOOL)registerMode;
- (void)setSubmitting:(BOOL)submitting
         registerMode:(BOOL)registerMode
          loginMethod:(SpotifyAuthLoginMethod)loginMethod;

@end

NS_ASSUME_NONNULL_END
