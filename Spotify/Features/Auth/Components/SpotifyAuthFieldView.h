//
//  SpotifyAuthFieldView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthFieldView : UIView

@property (nonatomic, strong, readonly) UITextField *textField;
@property (nonatomic, strong, readonly) UIImageView *iconView;
@property (nonatomic, strong, readonly, nullable) UIButton *secureToggleButton;

- (instancetype)initWithPlaceholder:(NSString *)placeholder
                              symbol:(NSString *)symbol
                            secure:(BOOL)secure;

@end

NS_ASSUME_NONNULL_END
