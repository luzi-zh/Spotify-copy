//
//  SpotifyAuthCoordinator.m
//  Spotify
//

#import "SpotifyAuthCoordinator.h"
#import "SpotifyAuthService.h"
#import "SpotifyAuthViewController.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifySessionManager.h"

@interface SpotifyAuthCoordinator ()

@property (nonatomic, weak) UIViewController *presenter;
@property (nonatomic, assign) BOOL authenticationBypassedForDebug;

@end

@implementation SpotifyAuthCoordinator

- (instancetype)initWithPresenter:(UIViewController *)presenter {
    self = [super init];
    if (self) {
        _presenter = presenter;
        [self configureForLaunch];
    }
    return self;
}

- (BOOL)shouldPresentAuthentication {
#if DEBUG
    if (self.authenticationBypassedForDebug) {
        return NO;
    }
#endif
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    return !session.isAuthenticated;
}

- (void)configureForLaunch {
#if DEBUG
    NSDictionary<NSString *, NSString *> *environment = [NSProcessInfo processInfo].environment;
    self.authenticationBypassedForDebug = [environment[@"SPOTIFY_SKIP_AUTH"] boolValue];
    if ([environment[@"SPOTIFY_SHOW_AUTH"] boolValue]) {
        [[SpotifySessionManager sharedManager] signOut];
    }
#endif
}

- (void)presentAuthenticationIfNeeded {
    if (!self.presenter || self.presenter.presentedViewController) {
        return;
    }

    __weak typeof(self) weakSelf = self;
    SpotifyAuthViewController *authViewController =
        [[SpotifyAuthViewController alloc] initWithCompletion:^(SpotifyAuthResult *result) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        SpotifySessionManager *session = [SpotifySessionManager sharedManager];
        if (result.isGuest) {
            [session startGuestSession];
        } else {
            [session signInWithAccount:result.account
                           displayName:result.displayName
                          remoteUserID:result.remoteUserID
                       avatarURLString:result.avatarURLString
                          sessionCookie:result.cookie];
        }
        [strongSelf.presenter dismissViewControllerAnimated:YES completion:^{
            if (strongSelf.messageBlock) {
                strongSelf.messageBlock(result.isGuest ? @"已进入游客模式" : @"登录成功");
            }
        }];
    }];
    [self.presenter presentViewController:authViewController animated:YES completion:nil];
}

- (void)logout {
    SpotifyAuthService *authService = [[SpotifyAuthService alloc] init];
    [authService logoutWithCompletion:^(NSError *error) {}];
    [[SpotifySessionManager sharedManager] signOut];
    [[SpotifyPlaybackManager sharedManager] pause];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self presentAuthenticationIfNeeded];
    });
}

- (void)signOutAndPresentAuthentication {
    [self logout];
}

@end
