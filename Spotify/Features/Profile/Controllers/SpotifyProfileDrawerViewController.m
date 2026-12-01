//
//  SpotifyProfileDrawerViewController.m
//  Spotify
//

#import "SpotifyProfileDrawerViewController.h"
#import "SpotifyAvatarPicker.h"
#import "SpotifyFollowingStore.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyProfileDrawerContentView.h"
#import "SpotifySessionManager.h"
#import "SpotifyTheme.h"
#import "SpotifyUserPlaylistStore.h"
#import <Masonry/Masonry.h>

@interface SpotifyProfileDrawerViewController ()

@property (nonatomic, strong) UIButton *dimmerButton;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) SpotifyProfileDrawerContentView *contentView;
@property (nonatomic, strong, nullable) SpotifyAvatarPicker *avatarPicker;
@property (nonatomic, assign) BOOL hasAnimatedIn;
@property (nonatomic, assign) BOOL closing;

@end

@implementation SpotifyProfileDrawerViewController

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        self.modalPresentationStyle = UIModalPresentationOverFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;
    self.view.accessibilityViewIsModal = YES;
    [self buildView];
    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(sessionDidChange:)
               name:SpotifySessionDidChangeNotification
             object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)sessionDidChange:(NSNotification *)notification {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    [self.contentView updateAvatarWithDisplayName:session.displayName
                                      avatarImage:session.customAvatarImage
                                  avatarURLString:session.avatarURLString];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self setNeedsStatusBarAppearanceUpdate];
    if (self.hasAnimatedIn) {
        return;
    }
    self.hasAnimatedIn = YES;
    [self.view layoutIfNeeded];

    self.dimmerButton.alpha = 0.0;
    self.panelView.transform =
        CGAffineTransformMakeTranslation(CGRectGetWidth(self.panelView.bounds) + 44.0, 0.0);
    [UIView animateWithDuration:0.22 animations:^{
        self.dimmerButton.alpha = 1.0;
    }];
    [UIView animateWithDuration:0.32
                          delay:0.0
         usingSpringWithDamping:0.94
          initialSpringVelocity:0.25
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.panelView.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)buildView {
    self.dimmerButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.dimmerButton.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.45];
    self.dimmerButton.accessibilityLabel = @"关闭账户抽屉";
    [self.dimmerButton addTarget:self
                          action:@selector(dismissTapped:)
                forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.dimmerButton];

    self.panelView = [[UIView alloc] initWithFrame:CGRectZero];
    self.panelView.backgroundColor = [SpotifyTheme background];
    self.panelView.layer.cornerRadius = 16.0;
    self.panelView.layer.maskedCorners =
        kCALayerMinXMinYCorner | kCALayerMinXMaxYCorner;
    self.panelView.layer.shadowColor = UIColor.blackColor.CGColor;
    self.panelView.layer.shadowOpacity = 0.24;
    self.panelView.layer.shadowRadius = 20.0;
    self.panelView.layer.shadowOffset = CGSizeMake(-8.0, 0.0);
    self.panelView.clipsToBounds = YES;
    [self.view addSubview:self.panelView];

    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    SpotifyPlaybackManager *playback = [SpotifyPlaybackManager sharedManager];
    NSInteger likedCount = (NSInteger)playback.likedTracks.count;
    NSInteger playlistCount =
        [SpotifyUserPlaylistStore sharedStore].totalUserPlaylistCount;
    NSInteger followingCount =
        [SpotifyFollowingStore sharedStore].followedCount;
    self.contentView =
        [[SpotifyProfileDrawerContentView alloc] initWithDisplayName:session.displayName
                                                             account:session.account
                                                             isGuest:session.isGuest
                                                          likedCount:likedCount
                                                       playlistCount:playlistCount
                                                      followingCount:followingCount];
    [self.panelView addSubview:self.contentView];
    [self bindContentActions];

    [self.dimmerButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.view);
    }];
    [self.panelView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.bottom.trailing.equalTo(self.view);
        make.width.equalTo(self.view).offset(-48.0).priorityHigh();
        make.width.lessThanOrEqualTo(@420.0);
        make.width.mas_greaterThanOrEqualTo(300.0);
    }];
    [self.contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.panelView);
    }];
}

- (void)bindContentActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.closeBlock = ^{
        [weakSelf closeWithCompletion:nil];
    };
    self.contentView.avatarTappedBlock = ^{
        [weakSelf presentAvatarPicker];
    };
    self.contentView.actionBlock = ^(NSString *title) {
        [weakSelf closeWithCompletion:^{
            if (weakSelf.actionBlock) weakSelf.actionBlock(title);
        }];
    };
    self.contentView.switchAccountBlock = ^{
        [weakSelf closeWithCompletion:^{
            if (weakSelf.switchAccountBlock) weakSelf.switchAccountBlock();
        }];
    };
    self.contentView.logoutBlock = ^{
        [weakSelf closeWithCompletion:^{
            if (weakSelf.logoutBlock) weakSelf.logoutBlock();
        }];
    };
    self.contentView.likedContentBlock = ^{
        [weakSelf closeWithCompletion:^{
            if (weakSelf.likedContentBlock) weakSelf.likedContentBlock();
        }];
    };
    self.contentView.playlistsBlock = ^{
        [weakSelf closeWithCompletion:^{
            if (weakSelf.playlistsBlock) weakSelf.playlistsBlock();
        }];
    };
    self.contentView.followingBlock = ^{
        [weakSelf closeWithCompletion:^{
            if (weakSelf.followingBlock) weakSelf.followingBlock();
        }];
    };
}

- (void)presentAvatarPicker {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    self.avatarPicker = [[SpotifyAvatarPicker alloc] init];
    __weak typeof(self) weakSelf = self;
    [self.avatarPicker presentFromViewController:self
                                 hasCustomAvatar:(session.customAvatarImage != nil)
                                      completion:^(UIImage *selectedImage, BOOL didRemove) {
        weakSelf.avatarPicker = nil;
        if (didRemove) {
            [[SpotifySessionManager sharedManager] updateAvatarImage:nil];
        } else if (selectedImage != nil) {
            [[SpotifySessionManager sharedManager] updateAvatarImage:selectedImage];
        }
    }];
}

- (void)dismissTapped:(id)sender {
    [self closeWithCompletion:nil];
}

- (void)closeWithCompletion:(void (^)(void))completion {
    if (self.closing) {
        return;
    }
    self.closing = YES;
    [UIView animateWithDuration:0.22 animations:^{
        self.dimmerButton.alpha = 0.0;
        self.panelView.transform =
            CGAffineTransformMakeTranslation(CGRectGetWidth(self.panelView.bounds) + 44.0, 0.0);
    } completion:^(BOOL finished) {
        [self dismissViewControllerAnimated:NO completion:completion];
    }];
}

@end
