//
//  SpotifyAuthRememberedAccountsView.h
//  Spotify
//

#import <UIKit/UIKit.h>

@class SpotifyLocalAccount;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthRememberedAccountsView : UIView

@property (nonatomic, copy, nullable) void (^accountSelectedBlock)(SpotifyLocalAccount *account);
@property (nonatomic, assign, readonly) BOOL hasAccounts;

- (void)configureWithAccounts:(NSArray<SpotifyLocalAccount *> *)accounts
                selectedPhone:(nullable NSString *)selectedPhone;

@end

NS_ASSUME_NONNULL_END
