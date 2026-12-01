//
//  SpotifyAccountLibraryViewController.m
//  Spotify
//

#import "SpotifyAccountLibraryViewController.h"
#import "SpotifyAccountLibraryView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyFollowingStore.h"
#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifySessionManager.h"
#import "SpotifyTheme.h"
#import "SpotifyUserPlaylistStore.h"

@interface SpotifyAccountLibraryViewController ()

@property (nonatomic, assign) SpotifyAccountLibraryMode mode;
@property (nonatomic, strong) SpotifyAccountLibraryView *contentView;
@property (nonatomic, copy, nullable) NSString *followingErrorMessage;

@end

@implementation SpotifyAccountLibraryViewController

- (instancetype)initWithMode:(SpotifyAccountLibraryMode)mode {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _mode = mode;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.contentView =
        [[SpotifyAccountLibraryView alloc] initWithMode:self.mode];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self bindActions];
    [self observeChanges];
    [self reloadContent];
    if (self.mode == SpotifyAccountLibraryModeFollowing &&
        [SpotifySessionManager sharedManager].hasRemoteAccount) {
        [self refreshFollowing];
    }
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.backBlock = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    self.contentView.createPlaylistBlock = ^{
        [weakSelf presentCreatePlaylist];
    };
    self.contentView.emptyActionBlock = ^{
        [weakSelf handleEmptyAction];
    };
    self.contentView.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        [weakSelf presentCollection:collection];
    };
    self.contentView.followingToggledBlock = ^(SpotifyTrack *artist) {
        [[SpotifyFollowingStore sharedStore] toggleArtistFollowed:artist];
    };
}

- (void)observeChanges {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(dataDidChange:)
                   name:SpotifyFollowingDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(dataDidChange:)
                   name:SpotifyUserPlaylistsDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(dataDidChange:)
                   name:SpotifySessionDidChangeNotification
                 object:nil];
}

- (void)dataDidChange:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self reloadContent];
    });
}

- (void)refreshFollowing {
    self.followingErrorMessage = nil;
    __weak typeof(self) weakSelf = self;
    [[SpotifyFollowingStore sharedStore]
        refreshFromRemoteWithCompletion:^(NSArray<SpotifyTrack *> *artists, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.followingErrorMessage = error != nil ? SpotifyCopyFollowingErrorMessage : nil;
        [self reloadContent];
    }];
}

- (void)handleEmptyAction {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    if (self.mode == SpotifyAccountLibraryModeFollowing && session.isGuest) {
        void (^loginBlock)(void) = self.loginRequestedBlock;
        [self dismissViewControllerAnimated:YES completion:^{
            if (loginBlock) {
                loginBlock();
            }
        }];
        return;
    }
    if (self.mode == SpotifyAccountLibraryModeFollowing) {
        [self refreshFollowing];
    }
}

- (void)reloadContent {
    SpotifyUserPlaylistStore *playlistStore = [SpotifyUserPlaylistStore sharedStore];
    NSMutableArray<SpotifyTrack *> *playlists = [NSMutableArray array];
    NSMutableSet<NSString *> *seenPlaylistIDs = [NSMutableSet set];
    for (SpotifyTrack *playlist in playlistStore.playlists) {
        if (![seenPlaylistIDs containsObject:playlist.stableIdentifier]) {
            [seenPlaylistIDs addObject:playlist.stableIdentifier];
            [playlists addObject:playlist];
        }
    }
    for (SpotifyTrack *playlist in playlistStore.remotePlaylists) {
        if (![seenPlaylistIDs containsObject:playlist.stableIdentifier]) {
            [seenPlaylistIDs addObject:playlist.stableIdentifier];
            [playlists addObject:playlist];
        }
    }

    SpotifyFollowingStore *following = [SpotifyFollowingStore sharedStore];
    NSMutableArray<SpotifyTrack *> *followedArtists = [NSMutableArray array];
    for (SpotifyTrack *artist in following.artists) {
        if ([following isArtistFollowed:artist]) {
            [followedArtists addObject:artist];
        }
    }

    BOOL isGuest = [SpotifySessionManager sharedManager].isGuest;
    [self.contentView configureWithPlaylists:playlists
                                     artists:following.artists
                             followedArtists:followedArtists
                                     isGuest:isGuest
                                errorMessage:self.followingErrorMessage];
}

- (void)presentCollection:(SpotifyTrack *)collection {
    if (self.presentedViewController) {
        return;
    }
    SpotifyPlaylistDetailViewController *detail =
        [[SpotifyPlaylistDetailViewController alloc]
            initWithCollection:collection];
    [self presentViewController:detail animated:YES completion:nil];
}

- (void)presentCreatePlaylist {
    if (self.presentedViewController) {
        return;
    }
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"新建歌单"
                                           message:@"为歌单取一个名字"
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"例如：周日清晨";
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.accessibilityLabel = @"歌单名称";
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"";
        SpotifyTrack *playlist =
            [[SpotifyUserPlaylistStore sharedStore] addPlaylistNamed:name];
        if (!playlist) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                UIAlertController *missingName =
                    [UIAlertController alertControllerWithTitle:@"无法创建歌单"
                                                       message:@"请先输入歌单名称。"
                                                preferredStyle:UIAlertControllerStyleAlert];
                [missingName addAction:[UIAlertAction actionWithTitle:@"好"
                                                              style:UIAlertActionStyleDefault
                                                            handler:nil]];
                [self presentViewController:missingName animated:YES completion:nil];
            });
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
