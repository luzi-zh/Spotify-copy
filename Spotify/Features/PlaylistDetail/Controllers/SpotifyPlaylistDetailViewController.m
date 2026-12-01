//
//  SpotifyPlaylistDetailViewController.m
//  Spotify
//

#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifyCollectionService.h"
#import "SpotifyCollectionHeaderView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyDemoData.h"
#import "SpotifyDetailSongRowView.h"
#import "SpotifyEmptyStateView.h"
#import "SpotifyMiniPlayerView.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyTheme.h"
#import "SpotifyUserPlaylistStore.h"
#import <Masonry/Masonry.h>

@interface SpotifyPlaylistDetailViewController ()

@property (nonatomic, strong) SpotifyTrack *collection;
@property (nonatomic, strong) NSArray<SpotifyTrack *> *tracks;
@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) SpotifyCollectionHeaderView *headerView;
@property (nonatomic, strong) UIStackView *songsStack;
@property (nonatomic, strong, nullable) UILabel *loadingLabel;
@property (nonatomic, strong) NSArray<SpotifyDetailSongRowView *> *songRows;
@property (nonatomic, strong) SpotifyMiniPlayerView *miniPlayerView;
@property (nonatomic, strong) SpotifyCollectionService *collectionService;
@property (nonatomic, assign) BOOL isRemoteCollection;
@property (nonatomic, copy, nullable) NSString *emptyMessage;

- (void)fetchRemoteTracks;
- (void)showSongListMessage:(NSString *)message;
- (void)rebuildSongRows;

@end

@implementation SpotifyPlaylistDetailViewController

- (instancetype)initWithCollection:(SpotifyTrack *)collection {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _collection = collection;
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        if ([collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDLikedMusic]) {
            _tracks = manager.likedTracks;
            _emptyMessage = @"还没有喜欢的歌曲\n在播放页点击爱心即可收藏";
        } else if ([collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDRecentPlays]) {
            _tracks = manager.recentTracks;
            _emptyMessage = @"还没有播放记录\n播放任意歌曲后会显示在这里";
        } else if (collection.localIdentifier.length > 0 &&
                   [[SpotifyUserPlaylistStore sharedStore]
                       playlistWithIdentifier:collection.localIdentifier] != nil) {
            _tracks = [[SpotifyUserPlaylistStore sharedStore]
                tracksForPlaylistWithIdentifier:collection.localIdentifier];
            _emptyMessage = SpotifyCopyUserPlaylistEmptyMessage;
        } else if (collection.hasRemoteResource &&
                   (collection.remoteType == SpotifyTrackRemoteTypePlaylist ||
                    collection.remoteType == SpotifyTrackRemoteTypeAlbum ||
                    collection.remoteType == SpotifyTrackRemoteTypeArtist ||
                    collection.remoteType == SpotifyTrackRemoteTypeRadio)) {
            _tracks = @[];
            _isRemoteCollection = YES;
        } else if (collection.isDemo && [SpotifyDemoData isEnabled]) {
            _tracks = [SpotifyDemoData tracksForCollection:collection];
            _emptyMessage = SpotifyCopyNoContentMessage;
        } else {
            _tracks = @[];
            _emptyMessage = SpotifyCopyNoContentMessage;
        }
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self buildBackground];
    [self buildInterface];
    [self observePlayback];
    [self refreshPlaybackUI];
    if (self.isRemoteCollection) {
        [self fetchRemoteTracks];
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateBackgroundGradient];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.backgroundGradient.frame = self.view.bounds;
    [CATransaction commit];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.collectionService cancel];
}

- (void)dealloc {
    [self.collectionService cancel];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)buildBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.locations = @[@0.0, @0.48, @1.0];
    self.backgroundGradient.startPoint = CGPointMake(0.0, 0.0);
    self.backgroundGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.view.layer addSublayer:self.backgroundGradient];
    [self updateBackgroundGradient];
}

- (void)updateBackgroundGradient {
    BOOL isLight = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleLight ||
        (self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleUnspecified &&
         [SpotifyTheme isLightAppearance]);
    NSArray<UIColor *> *palette =
        [SpotifyTheme paletteForIndex:self.collection.paletteIndex];
    UIColor *baseBackground =
        [[SpotifyTheme background] resolvedColorWithTraitCollection:self.traitCollection];
    CGFloat topAlpha = isLight ? 0.18 : 0.52;
    CGFloat midAlpha = isLight ? 0.08 : 0.15;
    self.backgroundGradient.colors = @[
        (id)[palette[0] colorWithAlphaComponent:topAlpha].CGColor,
        (id)[palette[1] colorWithAlphaComponent:midAlpha].CGColor,
        (id)baseBackground.CGColor
    ];
}

- (void)buildInterface {
    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [self.view addSubview:scrollView];

    UIView *contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [scrollView addSubview:contentView];

    UIStackView *contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 0.0;
    [contentView addSubview:contentStack];

    NSInteger initialTrackCount = self.tracks.count > 0
        ? self.tracks.count
        : self.collection.itemCount;
    self.headerView =
        [[SpotifyCollectionHeaderView alloc] initWithCollection:self.collection
                                                    trackCount:initialTrackCount];
    [contentStack addArrangedSubview:self.headerView];
    [self bindHeaderActions];

    self.songsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    self.songsStack.axis = UILayoutConstraintAxisVertical;
    self.songsStack.spacing = 0.0;
    [contentStack addArrangedSubview:self.songsStack];

    self.miniPlayerView = [[SpotifyMiniPlayerView alloc] initWithFrame:CGRectZero];
    [self.view addSubview:self.miniPlayerView];
    [self bindMiniPlayerActions];

    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.view.mas_safeAreaLayoutGuideTop);
        make.left.right.equalTo(self.view);
        make.bottom.equalTo(self.miniPlayerView.mas_top).offset(-4.0);
    }];
    [self.miniPlayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self.view).offset(8.0);
        make.right.equalTo(self.view).offset(-8.0);
        make.bottom.equalTo(self.view.mas_safeAreaLayoutGuideBottom).offset(-6.0);
        make.height.mas_equalTo(64.0);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(scrollView);
        make.width.equalTo(scrollView);
    }];
    [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(6.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.bottom.equalTo(contentView).offset(-20.0);
    }];

    if (self.isRemoteCollection) {
        [self showSongListMessage:@"正在从网易云音乐加载歌曲…"];
    } else if (self.tracks.count == 0 && self.emptyMessage.length > 0) {
        [self showSongListMessage:self.emptyMessage];
    } else {
        [self rebuildSongRows];
    }
}

- (void)fetchRemoteTracks {
    [self showSongListMessage:@"正在从网易云音乐加载歌曲…"];
    [self.collectionService cancel];
    self.collectionService = [[SpotifyCollectionService alloc] init];
    __weak typeof(self) weakSelf = self;
    [self.collectionService fetchTracksForCollection:self.collection
                                          completion:^(NSArray<SpotifyTrack *> *tracks,
                                                       NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.isRemoteCollection = NO;
        if (error != nil) {
            [self showErrorStateWithMessage:
                error.localizedDescription ?: @"歌曲加载失败，请检查网络后重试"];
            return;
        }
        if (tracks.count == 0) {
            self.tracks = @[];
            [self showSongListMessage:self.emptyMessage ?: SpotifyCopyNoContentMessage];
            [self.headerView updateTrackCount:0];
            return;
        }
        self.tracks = tracks;
        [self rebuildSongRows];
        [self refreshPlaybackUI];
    }];
}

- (void)showErrorStateWithMessage:(NSString *)message {
    for (UIView *view in self.songsStack.arrangedSubviews.copy) {
        [self.songsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.songRows = @[];
    self.loadingLabel = nil;
    SpotifyEmptyStateView *errorView =
        [[SpotifyEmptyStateView alloc] initWithSymbolName:@"wifi.exclamationmark"
                                                    title:@"歌曲加载失败"
                                                  message:message
                                              actionTitle:SpotifyCopyRetryAction];
    __weak typeof(self) weakSelf = self;
    errorView.actionBlock = ^{
        [weakSelf fetchRemoteTracks];
    };
    [self.songsStack addArrangedSubview:errorView];
}

- (void)showSongListMessage:(NSString *)message {
    for (UIView *view in self.songsStack.arrangedSubviews.copy) {
        [self.songsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.songRows = @[];
    self.loadingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.loadingLabel.text = message;
    self.loadingLabel.textColor = [SpotifyTheme secondaryText];
    self.loadingLabel.font =
        [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightRegular];
    self.loadingLabel.textAlignment = NSTextAlignmentCenter;
    self.loadingLabel.numberOfLines = 2;
    [self.songsStack addArrangedSubview:self.loadingLabel];
    [self.loadingLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(88.0);
    }];
}

- (void)rebuildSongRows {
    for (UIView *view in self.songsStack.arrangedSubviews.copy) {
        [self.songsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.loadingLabel = nil;

    NSMutableArray<SpotifyDetailSongRowView *> *rows = [NSMutableArray array];
    for (NSInteger index = 0; index < self.tracks.count; index++) {
        SpotifyDetailSongRowView *row =
            [[SpotifyDetailSongRowView alloc] initWithTrack:self.tracks[(NSUInteger)index]
                                                    index:index];
        row.tag = index;
        [row addTarget:self
                action:@selector(songTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [self.songsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(64.0);
        }];
        [rows addObject:row];
    }
    self.songRows = rows;
    [self.headerView updateTrackCount:self.tracks.count];
}

- (void)bindHeaderActions {
    __weak typeof(self) weakSelf = self;
    self.headerView.backBlock = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    self.headerView.moreBlock = ^{
        [weakSelf showMoreActions];
    };
    self.headerView.playBlock = ^{
        [weakSelf playCollection];
    };
    self.headerView.shuffleBlock = ^{
        [weakSelf shuffleCollection];
    };
}

- (void)bindMiniPlayerActions {
    __weak typeof(self) weakSelf = self;
    self.miniPlayerView.openPlayerBlock = ^{
        [weakSelf presentNowPlaying];
    };
    self.miniPlayerView.playToggledBlock = ^{
        [[SpotifyPlaybackManager sharedManager] togglePlayback];
    };
    self.miniPlayerView.likeToggledBlock = ^{
        [[SpotifyPlaybackManager sharedManager] toggleCurrentTrackLike];
        [weakSelf refreshPlaybackUI];
    };
}

- (void)observePlayback {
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
               selector:@selector(localCollectionDidChange:)
                   name:SpotifyPlaybackLibraryDidChangeNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(localCollectionDidChange:)
                   name:SpotifyUserPlaylistsDidChangeNotification
                 object:nil];
}

- (void)localCollectionDidChange:(NSNotification *)notification {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    if ([self.collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDLikedMusic]) {
        self.tracks = manager.likedTracks;
    } else if ([self.collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDRecentPlays]) {
        self.tracks = manager.recentTracks;
    } else if (self.collection.localIdentifier.length > 0 &&
               [[SpotifyUserPlaylistStore sharedStore]
                   playlistWithIdentifier:self.collection.localIdentifier] != nil) {
        self.tracks = [[SpotifyUserPlaylistStore sharedStore]
            tracksForPlaylistWithIdentifier:self.collection.localIdentifier];
    } else {
        return;
    }

    if (self.tracks.count == 0) {
        [self showSongListMessage:self.emptyMessage ?: SpotifyCopyNoContentMessage];
        [self.headerView updateTrackCount:0];
    } else {
        [self rebuildSongRows];
    }
    [self refreshPlaybackUI];
}

- (void)playbackStateChanged:(NSNotification *)notification {
    [self refreshPlaybackUI];
}

- (void)playbackProgressChanged:(NSNotification *)notification {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.miniPlayerView setPlaybackProgress:manager.progress];
}

- (void)refreshPlaybackUI {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *currentTrack = manager.currentTrack;
    self.miniPlayerView.hidden = currentTrack == nil;
    if (currentTrack) {
        [self.miniPlayerView configureWithTrack:currentTrack];
        [self.miniPlayerView setPlaying:manager.isPlaying];
        [self.miniPlayerView setLiked:[manager isCurrentTrackLiked]];
        [self.miniPlayerView setTrialPreview:manager.isCurrentTrackTrialPreview];
        [self.miniPlayerView setPlaybackProgress:manager.progress];
    }
    for (SpotifyDetailSongRowView *row in self.songRows) {
        [row setCurrent:[row.track isEqual:currentTrack]];
    }
    BOOL collectionIsCurrent = currentTrack && [self.tracks containsObject:currentTrack];
    [self.headerView setPlaying:collectionIsCurrent && manager.isPlaying];
}

- (void)songTapped:(SpotifyDetailSongRowView *)sender {
    [[SpotifyPlaybackManager sharedManager] playTrack:sender.track inQueue:self.tracks];
    [self presentNowPlaying];
}

- (void)playCollection {
    if (self.tracks.count == 0) {
        return;
    }
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    if (manager.currentTrack && [self.tracks containsObject:manager.currentTrack]) {
        [manager togglePlayback];
        return;
    }
    [manager loadQueue:self.tracks startIndex:0 autoplay:YES];
}

- (void)shuffleCollection {
    if (self.tracks.count == 0) {
        return;
    }
    [[SpotifyPlaybackManager sharedManager] playShuffledQueue:self.tracks];
}

- (void)presentNowPlaying {
    if (self.presentedViewController) {
        return;
    }
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyNowPlayingViewController *player =
        [[SpotifyNowPlayingViewController alloc] initWithTracks:manager.queue
                                                     startIndex:manager.currentIndex];
    [self presentViewController:player animated:YES completion:nil];
}

- (void)showMoreActions {
    if (self.tracks.count == 0) {
        return;
    }
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:self.collection.title
                                           message:nil
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:@"加入播放队列"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        [manager addTracksToQueue:self.tracks];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.22 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [self showConfirmationWithTitle:@"已加入播放队列"
                                    message:[NSString stringWithFormat:@"接下来会播放 %lu 首歌曲",
                                             (unsigned long)self.tracks.count]];
        });
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"分享歌单"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [self shareCollection];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetWidth(self.view.bounds) - 40.0,
                   CGRectGetMinY(self.view.safeAreaLayoutGuide.layoutFrame) + 20.0,
                   1.0,
                   1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)showConfirmationWithTitle:(NSString *)title message:(NSString *)message {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                           message:message
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好"
                                             style:UIAlertActionStyleDefault
                                           handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)shareCollection {
    NSString *text =
        [NSString stringWithFormat:@"%@ — %@", self.collection.title, self.collection.artist];
    UIActivityViewController *activity =
        [[UIActivityViewController alloc] initWithActivityItems:@[text]
                                          applicationActivities:nil];
    activity.popoverPresentationController.sourceView = self.view;
    activity.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(self.view.bounds),
                   CGRectGetMaxY(self.view.bounds) - 50.0,
                   1.0,
                   1.0);
    [self presentViewController:activity animated:YES completion:nil];
}

@end
