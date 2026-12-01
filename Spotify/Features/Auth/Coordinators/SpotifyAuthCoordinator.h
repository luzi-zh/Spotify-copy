//
//  SpotifyAuthCoordinator.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAuthCoordinator : NSObject

@property (nonatomic, copy, nullable) void (^messageBlock)(NSString *message);

- (instancetype)initWithPresenter:(UIViewController *)presenter;
- (BOOL)shouldPresentAuthentication;
- (void)presentAuthenticationIfNeeded;
- (void)signOutAndPresentAuthentication;

@end

NS_ASSUME_NONNULL_END
