//
//  SpotifyAccountSettingsView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAccountSettingSection.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountSettingsView : UIView

@property (nonatomic, copy, nullable) void (^backBlock)(void);
@property (nonatomic, copy, nullable) void (^avatarTappedBlock)(void);
@property (nonatomic, copy, nullable) void (^itemSelectedBlock)(
    SpotifyAccountSettingItem *item);
@property (nonatomic, copy, nullable) void (^itemToggledBlock)(
    SpotifyAccountSettingItem *item, BOOL on);

- (void)configureProfileAvatarWithDisplayName:(nullable NSString *)displayName
                                  avatarImage:(nullable UIImage *)avatarImage
                              avatarURLString:(nullable NSString *)avatarURLString
                                      visible:(BOOL)visible;
- (void)configureWithTitle:(NSString *)title
                  subtitle:(NSString *)subtitle
                  sections:(NSArray<SpotifyAccountSettingSection *> *)sections;
- (void)refreshAppearance;
- (void)showMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
