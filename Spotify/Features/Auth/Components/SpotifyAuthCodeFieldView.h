//
//  SpotifyAuthCodeFieldView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthCodeFieldView : UIView

@property (nonatomic, strong, readonly) UITextField *textField;
@property (nonatomic, copy, nullable) void (^sendCodeBlock)(void);

- (void)setSendingCode:(BOOL)sendingCode;
- (void)startCountdownFromSeconds:(NSInteger)seconds;
- (void)stopCountdown;

@end

NS_ASSUME_NONNULL_END
