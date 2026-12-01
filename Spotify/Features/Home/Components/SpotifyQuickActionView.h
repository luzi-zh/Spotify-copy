//
//  SpotifyQuickActionView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyQuickActionView : UIControl

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                  accentColor:(UIColor *)accentColor;

@end

NS_ASSUME_NONNULL_END
