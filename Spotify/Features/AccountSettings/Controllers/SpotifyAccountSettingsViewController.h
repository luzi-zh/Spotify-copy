//
//  SpotifyAccountSettingsViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifyAccountSettingsPage) {
    SpotifyAccountSettingsPageProfile = 0,
    SpotifyAccountSettingsPageSecurity = 1,
    SpotifyAccountSettingsPageNotifications = 2,
    SpotifyAccountSettingsPageAppearance = 3,
    SpotifyAccountSettingsPageStorage = 4
};

@interface SpotifyAccountSettingsViewController : UIViewController

- (instancetype)initWithPage:(SpotifyAccountSettingsPage)page;

@end

NS_ASSUME_NONNULL_END
