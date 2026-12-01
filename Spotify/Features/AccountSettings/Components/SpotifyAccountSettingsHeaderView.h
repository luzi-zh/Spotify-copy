//
//  SpotifyAccountSettingsHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountSettingsHeaderView : UIView

@property (nonatomic, copy, nullable) void (^backBlock)(void);

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle;
- (void)updateWithTitle:(NSString *)title subtitle:(NSString *)subtitle;

@end

NS_ASSUME_NONNULL_END
