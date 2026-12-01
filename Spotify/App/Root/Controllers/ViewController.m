
#import "ViewController.h"
#import "SpotifyAuthCoordinator.h"
#import "SpotifyAccountLibraryViewController.h"
#import "SpotifyAccountSettingsViewController.h"
#import "SpotifyContentCopy.h"
#import "SpotifyDemoData.h"
#import "SpotifyHomeViewController.h"
#import "SpotifyLibraryViewController.h"
#import "SpotifyLaunchConfiguration.h"
#import "SpotifyLyricsViewController.h"
#import "SpotifyMiniPlayerView.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifyProfileDrawerViewController.h"
#import "SpotifyQueueViewController.h"
#import "SpotifySearchResultsViewController.h"
#import "SpotifySearchViewController.h"
#import "SpotifyTabBarView.h"
#import "SpotifyTheme.h"
#import "SpotifyToastPresenter.h"
#import "SpotifyUserPlaylistStore.h"
#import <Masonry/Masonry.h>

@interface ViewController ()

@property (nonatomic, strong) UIView *pageHostView;
@property (nonatomic, strong) SpotifyHomeViewController *homeViewController;
@property (nonatomic, strong) SpotifySearchViewController *searchViewController;
@property (nonatomic, strong) SpotifyLibraryViewController *libraryViewController;
@property (nonatomic, strong) SpotifyMiniPlayerView *miniPlayerView;
@property (nonatomic, strong) SpotifyTabBarView *tabBarView;
@property (nonatomic, strong) NSArray<UIViewController *> *pages;
@property (nonatomic, assign) NSInteger selectedTabIndex;
@property (nonatomic, assign) BOOL didHandleDebugLaunchPresentation;
@property (nonatomic, assign) CGFloat lastMiniPlayerProgress;
@property (nonatomic, strong) SpotifyAuthCoordinator *authCoordinator;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    [SpotifyTheme applyAppearanceToApplication];
    self.view.backgroundColor = [SpotifyTheme background];
    self.selectedTabIndex = 0;
    self.authCoordinator = [[SpotifyAuthCoordinator alloc] initWithPresenter:self];
    __weak typeof(self) weakSelf = self;
    self.authCoordinator.messageBlock = ^(NSString *message) {
        [weakSelf showToast:message];
    };

    [self buildPages];
    [self buildMiniPlayer];
    [self buildTabBar];
    [self installInitialTrack];

    [self switchToTabAtIndex:[SpotifyLaunchConfiguration initialTabIndex] animated:NO];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [SpotifyTheme applyAppearanceToApplication];
    [self setNeedsStatusBarAppearanceUpdate];
    [self.homeViewController updateGreeting];

    if ([self.authCoordinator shouldPresentAuthentication]) {
        [self.authCoordinator presentAuthenticationIfNeeded];
        return;
    }
    [self.homeViewController playEntranceAnimationIfNeeded];

#if DEBUG
    if (!self.didHandleDebugLaunchPresentation) {
        self.didHandleDebugLaunchPresentation = YES;
        NSInteger filterIndex = [SpotifyLaunchConfiguration homeFilterIndex];
        if (filterIndex >= 0) {
            [self.homeViewController debugApplyFilterAtIndex:filterIndex];
        }
        __weak typeof(self) weakSelf = self;
        [SpotifyLaunchConfiguration handleDebugPresentationWithScrollBlock:^{
            [self.homeViewController debugScrollMadeForYouShelfToEnd];
        } openPlayerBlock:^{
            [weakSelf presentPlayerAtCurrentTrack];
        } openDetailBlock:^{
            SpotifyTrack *collection =
                [[SpotifyTrack alloc] initWithTitle:@"霓虹地平线"
                                            artist:@"合成器浪潮精选"
                                      artworkTitle:@"霓虹"
                                      paletteIndex:6];
            [weakSelf openCollection:collection];
        }];
        if ([SpotifyLaunchConfiguration shouldPresentLyrics]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.1 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                UIViewController *player = weakSelf.presentedViewController;
                SpotifyTrack *track =
                    [SpotifyPlaybackManager sharedManager].currentTrack;
                if (!player || player.presentedViewController || !track) {
                    return;
                }
                SpotifyLyricsViewController *lyrics =
                    [[SpotifyLyricsViewController alloc] initWithTrack:track];
                [player presentViewController:lyrics animated:YES completion:nil];
            });
        }
        if ([SpotifyLaunchConfiguration shouldPresentProfileDrawer]) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [weakSelf presentProfileDrawer];
            });
        }
        NSString *searchQuery = [SpotifyLaunchConfiguration debugSearchQuery];
        if (searchQuery.length > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [weakSelf.searchViewController debugApplySearchQuery:searchQuery];
            });
        }
        if ([SpotifyLaunchConfiguration shouldPresentQueue]) {
            SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
            if (manager.queue.count < 2 && [SpotifyDemoData isEnabled]) {
                SpotifyTrack *collection = [SpotifyDemoData featuredMix];
                [manager loadQueue:[SpotifyDemoData tracksForCollection:collection]
                        startIndex:0
                          autoplay:YES];
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                UIViewController *presenter =
                    weakSelf.presentedViewController ?: weakSelf;
                if (presenter.presentedViewController) {
                    return;
                }
                SpotifyQueueViewController *queue =
                    [[SpotifyQueueViewController alloc] initWithNibName:nil bundle:nil];
                [presenter presentViewController:queue animated:YES completion:nil];
            });
        }
        NSString *accountDestination =
            [SpotifyLaunchConfiguration debugAccountDestination];
        if (accountDestination.length > 0) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                [weakSelf openAccountDestination:accountDestination];
            });
        }
    }
#endif
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)themeDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        [SpotifyTheme applyAppearanceToApplication];
        [self setNeedsStatusBarAppearanceUpdate];
    });
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)buildPages {
    self.pageHostView = [[UIView alloc] initWithFrame:CGRectZero];
    self.pageHostView.backgroundColor = [SpotifyTheme background];
    [self.view addSubview:self.pageHostView];

    self.homeViewController = [[SpotifyHomeViewController alloc] initWithNibName:nil bundle:nil];
    self.searchViewController = [[SpotifySearchViewController alloc] initWithNibName:nil bundle:nil];
    self.libraryViewController = [[SpotifyLibraryViewController alloc] initWithNibName:nil bundle:nil];
    self.pages = @[
        self.homeViewController,
        self.searchViewController,
        self.libraryViewController
    ];

    __weak typeof(self) weakSelf = self;
    self.homeViewController.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        [weakSelf openCollection:collection];
    };
    self.homeViewController.actionBlock = ^(NSString *message) {
        [weakSelf showToast:message];
    };
    self.homeViewController.profileSelectedBlock = ^{
        [weakSelf presentProfileDrawer];
    };
    self.homeViewController.searchSelectedBlock = ^{
        [weakSelf switchToTabAtIndex:1 animated:YES];
    };
    self.homeViewController.searchKeywordSelectedBlock = ^(NSString *keyword) {
        [weakSelf presentSearchResultsForQuery:keyword];
    };
    self.searchViewController.actionBlock = ^(NSString *message) {
        [weakSelf showToast:message];
    };
    self.searchViewController.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        [weakSelf openCollection:collection];
    };
    self.libraryViewController.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        [weakSelf openCollection:collection];
    };
    self.libraryViewController.actionBlock = ^(NSString *message) {
        [weakSelf showToast:message];
    };

    for (UIViewController *pageController in self.pages) {
        [self addChildViewController:pageController];
        pageController.view.hidden = YES;
        [self.pageHostView addSubview:pageController.view];
        [pageController.view mas_makeConstraints:^(MASConstraintMaker *make) {
            make.edges.equalTo(self.pageHostView);
        }];
        [pageController didMoveToParentViewController:self];
    }
}

- (void)buildMiniPlayer {
    self.miniPlayerView = [[SpotifyMiniPlayerView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.miniPlayerView];

    __weak typeof(self) weakSelf = self;
    self.miniPlayerView.openPlayerBlock = ^{
        [weakSelf presentPlayerAtCurrentTrack];
    };
    self.miniPlayerView.playToggledBlock = ^{
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        [manager togglePlayback];
        [weakSelf showToast:manager.isPlaying ? @"已继续播放" : @"已暂停播放"];
    };
    self.miniPlayerView.likeToggledBlock = ^{
        BOOL liked =
            [[SpotifyPlaybackManager sharedManager] toggleCurrentTrackLike];
        UINotificationFeedbackGenerator *feedback =
            [UINotificationFeedbackGenerator new];
        [feedback notificationOccurred:UINotificationFeedbackTypeSuccess];
        [weakSelf refreshPlaybackUI];
        [weakSelf showToast:liked ? @"已添加到喜欢的音乐" : @"已从喜欢的音乐移除"];
    };

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(playbackStateChanged:)
                   name:SpotifyPlaybackStateDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(playbackProgressChanged:)
                   name:SpotifyPlaybackProgressDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(playbackErrorOccurred:)
                   name:SpotifyPlaybackErrorDidOccurNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(themeDidChange:)
                   name:SpotifyThemeDidChangeNotification
                 object:nil];
}

- (void)buildTabBar {
    self.tabBarView =
        [[SpotifyTabBarView alloc] initWithTitles:@[@"首页", @"搜索", @"音乐库"]
                                   normalSymbols:@[@"house", @"magnifyingglass", @"rectangle.stack"]
                                 selectedSymbols:@[@"house.fill", @"magnifyingglass", @"rectangle.stack.fill"]];
    [self.view addSubview:self.tabBarView];

    __weak typeof(self) weakSelf = self;
    self.tabBarView.tabSelectedBlock = ^(NSInteger index) {
        [weakSelf switchToTabAtIndex:index animated:YES];
    };

    [self.tabBarView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom);
        make.height.mas_equalTo(58.0);
    }];
    [self.miniPlayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view).offset(8.0);
        make.right.equalTo(self.view).offset(-8.0);
        make.bottom.equalTo(self.tabBarView.mas_top).offset(-6.0);
        make.height.mas_equalTo(64.0);
    }];
    [self.pageHostView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.miniPlayerView.mas_top).offset(-2.0);
    }];
}

- (void)installInitialTrack {
    SpotifyTrack *track = nil;
#if DEBUG
    if ([SpotifyLaunchConfiguration shouldPresentLyrics]) {
        track = [[SpotifyTrack alloc]
            initWithTitle:@"晴天"
                   artist:@"周杰伦"
             artworkTitle:@"晴天"
        artworkURLString:nil
             paletteIndex:2
          durationSeconds:269
               remoteType:SpotifyTrackRemoteTypeSong
                 remoteID:186016
            remoteSongID:186016
                itemCount:0];
    } else if ([SpotifyDemoData isEnabled]) {
        track = [SpotifyDemoData initialTrack];
    }
#endif
    if (track != nil) {
        [[SpotifyPlaybackManager sharedManager]
            loadQueue:@[track]
            startIndex:0
            autoplay:[SpotifyLaunchConfiguration shouldAutoplay]];
    }
    [self refreshPlaybackUI];
}

- (void)switchToTabAtIndex:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= self.pages.count) {
        return;
    }
    if (index == self.selectedTabIndex && !self.pages[index].view.hidden) {
        return;
    }

    [self.view endEditing:YES];
    self.selectedTabIndex = index;
    for (NSInteger pageIndex = 0; pageIndex < self.pages.count; pageIndex++) {
        UIViewController *pageController = self.pages[pageIndex];
        UIView *page = pageController.view;
        BOOL shouldShow = pageIndex == index;

        if (shouldShow) {
            page.hidden = NO;
            if (animated) {
                page.alpha = 0.0;
                page.transform = CGAffineTransformMakeTranslation(0.0, 5.0);
                [UIView animateWithDuration:0.2
                                      delay:0.0
                                    options:UIViewAnimationOptionCurveEaseOut |
                                            UIViewAnimationOptionBeginFromCurrentState
                                 animations:^{
                    page.alpha = 1.0;
                    page.transform = CGAffineTransformIdentity;
                } completion:nil];
            } else {
                page.alpha = 1.0;
                page.transform = CGAffineTransformIdentity;
            }
        } else {
            page.hidden = YES;
            page.alpha = 1.0;
            page.transform = CGAffineTransformIdentity;
        }
    }
    [self.tabBarView setSelectedIndex:index];
}

- (void)openCollection:(SpotifyTrack *)collection {
    if (collection == nil) {
        return;
    }
    if (collection.isPlayable) {
        [[SpotifyPlaybackManager sharedManager] playTrack:collection
                                                  inQueue:@[collection]];
        [self presentPlayerAtCurrentTrack];
        return;
    }
    BOOL isKnownLocal =
        [collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDLikedMusic] ||
        [collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDRecentPlays] ||
        (collection.localIdentifier.length > 0 &&
         [[SpotifyUserPlaylistStore sharedStore]
             playlistWithIdentifier:collection.localIdentifier] != nil);
    BOOL isAllowedDemo = collection.isDemo && [SpotifyDemoData isEnabled];
    if (!collection.hasRemoteResource && !isKnownLocal && !isAllowedDemo) {
        [self showToast:SpotifyCopyNoContentMessage];
        return;
    }
    if (self.presentedViewController) {
        return;
    }
    SpotifyPlaylistDetailViewController *detail =
        [[SpotifyPlaylistDetailViewController alloc] initWithCollection:collection];
    [self presentViewController:detail animated:YES completion:nil];
}

- (void)presentSearchResultsForQuery:(NSString *)query {
    NSString *trimmed = [query
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0 || self.presentedViewController) {
        return;
    }
    SpotifySearchResultsViewController *results =
        [[SpotifySearchResultsViewController alloc] initWithQuery:trimmed];
    [self presentViewController:results animated:YES completion:nil];
}

- (void)presentProfileDrawer {
    if (self.presentedViewController) {
        return;
    }
    SpotifyProfileDrawerViewController *drawer =
        [[SpotifyProfileDrawerViewController alloc] initWithNibName:nil bundle:nil];
    __weak typeof(self) weakSelf = self;
    drawer.actionBlock = ^(NSString *title) {
        [weakSelf openAccountDestination:title];
    };
    drawer.likedContentBlock = ^{
        [weakSelf presentLikedMusic];
    };
    drawer.playlistsBlock = ^{
        [weakSelf presentAccountLibraryWithMode:
            SpotifyAccountLibraryModePlaylists];
    };
    drawer.followingBlock = ^{
        [weakSelf presentAccountLibraryWithMode:
            SpotifyAccountLibraryModeFollowing];
    };
    drawer.switchAccountBlock = ^{
        [weakSelf.authCoordinator signOutAndPresentAuthentication];
    };
    drawer.logoutBlock = ^{
        [weakSelf.authCoordinator signOutAndPresentAuthentication];
    };
    [self presentViewController:drawer animated:NO completion:nil];
}

- (void)openAccountDestination:(NSString *)title {
    if ([title isEqualToString:@"喜欢"]) {
        [self presentLikedMusic];
    } else if ([title isEqualToString:@"歌单"]) {
        [self presentAccountLibraryWithMode:
            SpotifyAccountLibraryModePlaylists];
    } else if ([title isEqualToString:@"关注"]) {
        [self presentAccountLibraryWithMode:
            SpotifyAccountLibraryModeFollowing];
    } else if ([title isEqualToString:@"个人资料"]) {
        [self presentAccountSettingsPage:
            SpotifyAccountSettingsPageProfile];
    } else if ([title isEqualToString:@"账号与安全"]) {
        [self presentAccountSettingsPage:
            SpotifyAccountSettingsPageSecurity];
    } else if ([title isEqualToString:@"通知与消息"]) {
        [self presentAccountSettingsPage:
            SpotifyAccountSettingsPageNotifications];
    } else if ([title isEqualToString:@"外观与语言"]) {
        [self presentAccountSettingsPage:
            SpotifyAccountSettingsPageAppearance];
    } else if ([title isEqualToString:@"存储与下载"]) {
        [self presentAccountSettingsPage:
            SpotifyAccountSettingsPageStorage];
    }
}

- (void)presentLikedMusic {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *likedMusic = [[SpotifyTrack alloc]
        initWithTitle:@"喜欢的音乐"
               artist:manager.likedTracksSourceDescription
         artworkTitle:@"喜欢"
    artworkURLString:nil
         paletteIndex:5
      durationSeconds:0
           remoteType:SpotifyTrackRemoteTypeNone
             remoteID:0
        remoteSongID:0
            itemCount:(NSInteger)manager.likedTracks.count
      localIdentifier:SpotifyLocalCollectionIDLikedMusic
              albumID:0
           albumTitle:nil
                 demo:NO];
    [self openCollection:likedMusic];
}

- (void)presentAccountLibraryWithMode:(SpotifyAccountLibraryMode)mode {
    if (self.presentedViewController) {
        return;
    }
    SpotifyAccountLibraryViewController *library =
        [[SpotifyAccountLibraryViewController alloc] initWithMode:mode];
    __weak typeof(self) weakSelf = self;
    library.loginRequestedBlock = ^{
        [weakSelf.authCoordinator signOutAndPresentAuthentication];
    };
    [self presentViewController:library animated:YES completion:nil];
}

- (void)presentAccountSettingsPage:(SpotifyAccountSettingsPage)page {
    if (self.presentedViewController) {
        return;
    }
    SpotifyAccountSettingsViewController *settings =
        [[SpotifyAccountSettingsViewController alloc] initWithPage:page];
    [self presentViewController:settings animated:YES completion:nil];
}

- (void)presentPlayerAtCurrentTrack {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    if (self.presentedViewController || !manager.currentTrack) {
        return;
    }

    SpotifyNowPlayingViewController *player =
        [[SpotifyNowPlayingViewController alloc] initWithTracks:manager.queue
                                                     startIndex:manager.currentIndex];
    [self presentViewController:player animated:YES completion:nil];
}

- (void)playbackStateChanged:(NSNotification *)notification {
    [self refreshPlaybackUI];
}

- (void)playbackProgressChanged:(NSNotification *)notification {
    [self updateMiniPlayerProgressForce:NO];
}

- (void)updateMiniPlayerProgressForce:(BOOL)force {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    CGFloat progress = manager.progress;
    BOOL movedBackward = progress < self.lastMiniPlayerProgress;
    BOOL movedEnough = fabs(progress - self.lastMiniPlayerProgress) >= 0.005;
    if (!force && !movedBackward && !movedEnough) {
        return;
    }
    self.lastMiniPlayerProgress = progress;
    [self.miniPlayerView setPlaybackProgress:progress];
}

- (void)playbackErrorOccurred:(NSNotification *)notification {
    NSString *message = notification.userInfo[NSLocalizedDescriptionKey];
    if (message.length > 0) {
        [self showToast:message];
    }
}

- (void)refreshPlaybackUI {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *track = manager.currentTrack;
    BOOL showsMiniPlayer = track != nil;
    self.miniPlayerView.hidden = !showsMiniPlayer;
    [self.pageHostView mas_remakeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
        if (showsMiniPlayer) {
            make.bottom.equalTo(self.miniPlayerView.mas_top).offset(-2.0);
        } else {
            make.bottom.equalTo(self.tabBarView.mas_top);
        }
    }];
    if (!track) {
        return;
    }
    [self.miniPlayerView configureWithTrack:track];
    [self.miniPlayerView setPlaying:manager.isPlaying];
    [self.miniPlayerView setLiked:[manager isCurrentTrackLiked]];
    [self.miniPlayerView setTrialPreview:manager.isCurrentTrackTrialPreview];
    [self updateMiniPlayerProgressForce:YES];
}

- (void)showToast:(NSString *)message {
    [SpotifyToastPresenter showMessage:message inView:self.view anchor:self.miniPlayerView];
}

@end
