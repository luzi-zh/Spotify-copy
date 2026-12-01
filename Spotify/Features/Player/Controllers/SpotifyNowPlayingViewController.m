//
//  SpotifyNowPlayingViewController.m
//  Spotify
//

#import "SpotifyNowPlayingViewController.h"
#import "SpotifyContentCopy.h"
#import "SpotifyNowPlayingView.h"
#import "SpotifyImageLoader.h"
#import "SpotifyLyrics.h"
#import "SpotifyLyricsService.h"
#import "SpotifyLyricsViewController.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifyQueueViewController.h"
#import "SpotifyTrackShareLinkService.h"

@interface SpotifyNowPlayingViewController () <UIGestureRecognizerDelegate>

@property (nonatomic, strong) SpotifyNowPlayingView *contentView;
@property (nonatomic, assign) BOOL firstRender;
@property (nonatomic, strong) SpotifyLyricsService *lyricsService;
@property (nonatomic, strong, nullable) SpotifyLyrics *currentLyrics;
@property (nonatomic, copy, nullable) NSString *loadedLyricsTrackKey;
@property (nonatomic, assign) NSInteger lyricsRequestSerial;
@property (nonatomic, assign) NSInteger activeLyricLineIndex;

@end

@implementation SpotifyNowPlayingViewController

- (instancetype)initWithTracks:(NSArray<SpotifyTrack *> *)tracks
                    startIndex:(NSInteger)startIndex {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        if (!manager.currentTrack && tracks.count > 0) {
            [manager loadQueue:tracks startIndex:startIndex autoplay:NO];
        }
        _firstRender = YES;
        _lyricsService = [[SpotifyLyricsService alloc] init];
        _activeLyricLineIndex = NSNotFound;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.contentView = [[SpotifyNowPlayingView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self bindActions];
    [self observePlayback];
    [self installDismissGesture];
    [self refreshPlaybackUI];
}

- (void)dealloc {
    [self.lyricsService cancel];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.closeBlock = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    self.contentView.moreBlock = ^{
        [weakSelf showMoreActions];
    };
    self.contentView.playBlock = ^{
        [[SpotifyPlaybackManager sharedManager] togglePlayback];
    };
    self.contentView.previousBlock = ^{
        [[SpotifyPlaybackManager sharedManager] playPrevious];
    };
    self.contentView.nextBlock = ^{
        [[SpotifyPlaybackManager sharedManager] playNext];
    };
    self.contentView.shuffleBlock = ^{
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        [manager toggleShuffle];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
        [weakSelf.contentView showMessage:
            manager.isShuffleEnabled ? @"已开启随机播放" : @"已关闭随机播放"];
    };
    self.contentView.repeatBlock = ^{
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        [manager cycleRepeatMode];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
        NSString *message = @"已关闭循环播放";
        if (manager.repeatMode == SpotifyPlaybackRepeatModeAll) {
            message = @"已开启列表循环";
        } else if (manager.repeatMode == SpotifyPlaybackRepeatModeOne) {
            message = @"已开启单曲循环";
        }
        [weakSelf.contentView showMessage:message];
    };
    self.contentView.likeBlock = ^{
        BOOL liked =
            [[SpotifyPlaybackManager sharedManager] toggleCurrentTrackLike];
        UINotificationFeedbackGenerator *feedback =
            [UINotificationFeedbackGenerator new];
        [feedback notificationOccurred:UINotificationFeedbackTypeSuccess];
        [weakSelf refreshPlaybackUI];
        [weakSelf.contentView showMessage:
            liked ? @"已添加到喜欢的音乐" : @"已从喜欢的音乐移除"];
    };
    self.contentView.progressBlock = ^(CGFloat progress) {
        SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
        [manager seekToTime:progress * manager.duration];
    };
    self.contentView.shareBlock = ^{
        [weakSelf shareCurrentTrack];
    };
    self.contentView.queueBlock = ^{
        [weakSelf presentQueue];
    };
    self.contentView.lyricsBlock = ^{
        [weakSelf presentLyrics];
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
}

- (void)playbackStateChanged:(NSNotification *)notification {
    [self refreshPlaybackUI];
}

- (void)playbackProgressChanged:(NSNotification *)notification {
    [self updateProgress];
}

- (void)refreshPlaybackUI {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *track = manager.currentTrack;
    if (!track) {
        return;
    }
    [self.contentView updateTrack:track animated:!self.firstRender];
    [self.contentView updatePlaying:manager.isPlaying];
    [self.contentView updateLiked:[manager isCurrentTrackLiked]];
    [self.contentView updateTrialPreview:manager.isCurrentTrackTrialPreview
                                duration:manager.currentTrackTrialDuration];
    [self.contentView updateShuffleEnabled:manager.isShuffleEnabled];
    [self.contentView updateRepeatMode:manager.repeatMode];
    [self.contentView
        setShareEnabled:[SpotifyTrackShareLinkService canShareTrack:track]];
    if (![track.stableIdentifier isEqualToString:self.loadedLyricsTrackKey ?: @""]) {
        [self loadLyricsPreviewForTrack:track];
    }
    [self updateProgress];
    self.firstRender = NO;
}

- (void)updateProgress {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView updateProgress:manager.currentTime duration:manager.duration];
    if (self.currentLyrics.hasTimedLyrics) {
        NSInteger lineIndex = [self.currentLyrics lineIndexAtTime:manager.currentTime];
        if (lineIndex != self.activeLyricLineIndex) {
            self.activeLyricLineIndex = lineIndex;
            [self.contentView updateLyrics:self.currentLyrics
                           activeLineIndex:lineIndex
                                  animated:YES];
        }
    }
}

- (void)loadLyricsPreviewForTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return;
    }
    self.loadedLyricsTrackKey = track.stableIdentifier;
    NSInteger requestSerial = ++self.lyricsRequestSerial;
    self.currentLyrics = nil;
    self.activeLyricLineIndex = NSNotFound;
    [self.contentView showLyricsLoading];

    __weak typeof(self) weakSelf = self;
    [self.lyricsService
        fetchLyricsForTrack:track
                 completion:^(SpotifyLyrics *lyrics, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        SpotifyTrack *activeTrack = [SpotifyPlaybackManager sharedManager].currentTrack;
        if (!self || requestSerial != self.lyricsRequestSerial ||
            ![activeTrack.stableIdentifier isEqualToString:track.stableIdentifier]) {
            return;
        }
        if (error) {
            NSString *message = error.localizedDescription.length > 0
                ? error.localizedDescription
                : @"暂时无法加载歌词，轻点查看详情";
            [self.contentView showLyricsStatusMessage:message];
            return;
        }
        if (lyrics.lines.count == 0) {
            [self.contentView showLyricsStatusMessage:@"这首歌还没有歌词，轻点查看详情"];
            return;
        }

        self.currentLyrics = lyrics;
        NSInteger lineIndex = lyrics.hasTimedLyrics
            ? [lyrics lineIndexAtTime:[SpotifyPlaybackManager sharedManager].currentTime]
            : 0;
        self.activeLyricLineIndex = lineIndex;
        [self.contentView updateLyrics:lyrics
                       activeLineIndex:lineIndex
                              animated:NO];
    }];
}

- (void)showMoreActions {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *track = manager.currentTrack;
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:track.title
                                           message:track.artist
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    BOOL isLiked = [manager isCurrentTrackLiked];
    [sheet addAction:[UIAlertAction actionWithTitle:
        isLiked ? @"从喜欢的音乐移除" : @"添加到喜欢的音乐"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        BOOL liked = [manager toggleCurrentTrackLike];
        [weakSelf refreshPlaybackUI];
        [weakSelf.contentView showMessage:
            liked ? @"已添加到喜欢的音乐" : @"已从喜欢的音乐移除"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"加入播放队列"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [manager addTrackToQueue:track];
        [weakSelf.contentView showMessage:@"已加入播放队列"];
    }]];
    if (track.albumID > 0) {
        [sheet addAction:[UIAlertAction actionWithTitle:SpotifyCopyViewAlbumAction
                                                 style:UIAlertActionStyleDefault
                                               handler:^(UIAlertAction *action) {
            [weakSelf presentAlbumForTrack:track];
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    sheet.popoverPresentationController.sourceView = self.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetWidth(self.view.bounds) - 44.0, 44.0, 1.0, 1.0);
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)presentAlbumForTrack:(SpotifyTrack *)track {
    if (self.presentedViewController || track.albumID <= 0) {
        return;
    }
    NSString *albumTitle = track.albumTitle.length > 0 ? track.albumTitle : track.artworkTitle;
    SpotifyTrack *album = [[SpotifyTrack alloc]
        initWithTitle:albumTitle
               artist:track.artist
         artworkTitle:albumTitle
    artworkURLString:track.artworkURLString
         paletteIndex:track.paletteIndex
      durationSeconds:1
           remoteType:SpotifyTrackRemoteTypeAlbum
             remoteID:track.albumID
        remoteSongID:0
            itemCount:0
      localIdentifier:nil
              albumID:track.albumID
           albumTitle:albumTitle
                 demo:NO];
    SpotifyPlaylistDetailViewController *detail =
        [[SpotifyPlaylistDetailViewController alloc] initWithCollection:album];
    [self presentViewController:detail animated:YES completion:nil];
}

- (void)presentQueue {
    if (self.presentedViewController) {
        return;
    }
    SpotifyQueueViewController *queue =
        [[SpotifyQueueViewController alloc] initWithNibName:nil bundle:nil];
    [self presentViewController:queue animated:YES completion:nil];
}

- (void)presentLyrics {
    if (self.presentedViewController) {
        return;
    }
    SpotifyTrack *track = [SpotifyPlaybackManager sharedManager].currentTrack;
    if (track == nil) {
        return;
    }
    SpotifyLyricsViewController *lyrics =
        [[SpotifyLyricsViewController alloc] initWithTrack:track];
    [self presentViewController:lyrics animated:YES completion:nil];
}

- (void)shareCurrentTrack {
    SpotifyTrack *track = [SpotifyPlaybackManager sharedManager].currentTrack;
    if (![SpotifyTrackShareLinkService canShareTrack:track]) {
        return;
    }

    NSURL *shareURL = [SpotifyTrackShareLinkService shareURLForTrack:track];
    NSString *shareText =
        [NSString stringWithFormat:@"听《%@》— %@", track.title, track.artist];
    __weak typeof(self) weakSelf = self;
    void (^presentActivity)(UIImage *image) = ^(UIImage *image) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        NSMutableArray *activityItems = [NSMutableArray arrayWithObject:shareText];
        if (shareURL != nil) {
            [activityItems addObject:shareURL];
        }
        UIImage *shareImage = image ?: [self.contentView currentArtworkImage];
        if (shareImage != nil) {
            [activityItems addObject:shareImage];
        }

        UIActivityViewController *activity =
            [[UIActivityViewController alloc] initWithActivityItems:activityItems
                                              applicationActivities:nil];
        activity.popoverPresentationController.sourceView = self.view;
        activity.popoverPresentationController.sourceRect =
            CGRectMake(CGRectGetMidX(self.view.bounds),
                       CGRectGetMaxY(self.view.bounds) - 50.0,
                       1.0,
                       1.0);
        [self presentViewController:activity animated:YES completion:nil];
    };

    if (track.artworkURLString.length > 0) {
        [[SpotifyImageLoader sharedLoader]
            loadImageForURLString:track.artworkURLString
                       completion:presentActivity];
    } else {
        presentActivity(nil);
    }
}

- (void)installDismissGesture {
    UIPanGestureRecognizer *pan =
        [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                action:@selector(handleDismissPan:)];
    pan.maximumNumberOfTouches = 1;
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [self.view addGestureRecognizer:pan];
}

- (void)handleDismissPan:(UIPanGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateEnded) {
        return;
    }
    CGPoint velocity = [gesture velocityInView:self.view];
    CGPoint translation = [gesture translationInView:self.view];
    if (velocity.y > 500.0 && translation.y > 60.0 &&
        self.contentView.canBeginDismissGesture) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    return self.contentView.canBeginDismissGesture;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:
        (UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}

@end
