//
//  SpotifyAuthFormView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAuthCodeFieldView.h"
#import "SpotifyAuthFieldView.h"
#import "SpotifyAuthModeSelector.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthFormView : UIStackView

@property (nonatomic, assign, readonly) SpotifyAuthLoginMethod loginMethod;
@property (nonatomic, strong, readonly) SpotifyAuthFieldView *nicknameField;
@property (nonatomic, strong, readonly) SpotifyAuthFieldView *accountField;
@property (nonatomic, strong, readonly) SpotifyAuthCodeFieldView *codeField;
@property (nonatomic, strong, readonly) SpotifyAuthFieldView *passwordField;
@property (nonatomic, strong, readonly) SpotifyAuthFieldView *confirmPasswordField;
@property (nonatomic, copy, nullable) void (^loginMethodChangedBlock)(SpotifyAuthLoginMethod method);

- (void)setRegisterMode:(BOOL)registerMode;
- (void)setRegisterMode:(BOOL)registerMode loginMethod:(SpotifyAuthLoginMethod)loginMethod;

@end

NS_ASSUME_NONNULL_END
