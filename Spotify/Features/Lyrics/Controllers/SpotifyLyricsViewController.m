//
//  SpotifyLyricsViewController.m
//  Spotify
//

#import "SpotifyLyricsViewController.h"
#import "SpotifyLyricLine.h"
#import "SpotifyLyrics.h"
#import "SpotifyLyricsService.h"
#import "SpotifyLyricsView.h"
#import "SpotifyPlaybackManager.h"

@interface SpotifyLyricsViewController ()

@property (nonatomic, strong) SpotifyLyricsView *contentView;
@property (nonatomic, strong) SpotifyTrack *track;
@property (nonatomic, strong, nullable) SpotifyLyrics *lyrics;
@property (nonatomic, strong) SpotifyLyricsService *lyricsService;
@property (nonatomic, assign) NSInteger requestSerial;
@property (nonatomic, assign) NSInteger activeLineIndex;

@end

@implementation SpotifyLyricsViewController

- (instancetype)initWithTrack:(SpotifyTrack *)track {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _track = track;
        _lyricsService = [[SpotifyLyricsService alloc] init];
        _activeLineIndex = NSNotFound;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.contentView = [[SpotifyLyricsView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    [self bindActions];
    [self observePlayback];
    [self refreshPlaybackState];
    [self loadLyricsForTrack:self.track];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.lyricsService cancel];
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
    self.contentView.previousBlock = ^{
        [[SpotifyPlaybackManager sharedManager] playPrevious];
    };
    self.contentView.playBlock = ^{
        [[SpotifyPlaybackManager sharedManager] togglePlayback];
    };
    self.contentView.nextBlock = ^{
        [[SpotifyPlaybackManager sharedManager] playNext];
    };
    self.contentView.retryBlock = ^{
        [weakSelf loadLyricsForTrack:weakSelf.track];
    };
    self.contentView.lineSelectedBlock = ^(NSTimeInterval timestamp) {
        [[SpotifyPlaybackManager sharedManager] seekToTime:timestamp];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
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
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    SpotifyTrack *currentTrack = manager.currentTrack;
    if (currentTrack == nil) {
        [self dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    if (![self keyForTrack:currentTrack isEqualToTrack:self.track]) {
        self.track = currentTrack;
        [self.contentView updateTrack:currentTrack animated:YES];
        [self loadLyricsForTrack:currentTrack];
    } else {
        [self refreshPlaybackState];
    }
}

- (void)playbackProgressChanged:(NSNotification *)notification {
    [self refreshProgress];
}

- (void)refreshPlaybackState {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView updateTrack:manager.currentTrack ?: self.track animated:NO];
    [self.contentView updatePlaying:manager.isPlaying];
    [self refreshProgress];
}

- (void)refreshProgress {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView updateProgress:manager.progress];
    if (self.lyrics.hasTimedLyrics) {
        NSInteger lineIndex = [self.lyrics lineIndexAtTime:manager.currentTime];
        if (lineIndex != self.activeLineIndex) {
            self.activeLineIndex = lineIndex;
            [self.contentView updateActiveLine:lineIndex animated:YES];
        }
    }
}

- (void)loadLyricsForTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return;
    }
    self.requestSerial++;
    NSInteger requestSerial = self.requestSerial;
    self.lyrics = nil;
    self.activeLineIndex = NSNotFound;
    [self.contentView updateTrack:track animated:NO];
    [self.contentView showLoadingWithMessage:@"正在获取歌词…"];

    __weak typeof(self) weakSelf = self;
    [self.lyricsService
        fetchLyricsForTrack:track
                 completion:^(SpotifyLyrics *lyrics, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || requestSerial != self.requestSerial ||
            ![self keyForTrack:track isEqualToTrack:self.track]) {
            return;
        }
        if (error) {
            BOOL unsupported =
                [error.domain isEqualToString:SpotifyLyricsServiceErrorDomain] &&
                error.code == SpotifyLyricsServiceErrorUnsupportedTrack;
            [self.contentView
                showEmptyStateWithTitle:unsupported ? @"暂无歌词" : @"歌词加载失败"
                                message:error.localizedDescription
                            allowsRetry:!unsupported];
            return;
        }
        if (lyrics.lines.count == 0) {
            [self.contentView showEmptyStateWithTitle:@"这首歌还没有歌词"
                                             message:@"暂时没有可展示的歌词内容，稍后再来看看吧。"
                                         allowsRetry:YES];
            return;
        }

        self.lyrics = lyrics;
        [self.contentView showLyrics:lyrics forTrack:track];
        [self refreshPlaybackState];
        [self refreshProgress];
    }];
}

- (BOOL)keyForTrack:(SpotifyTrack *)firstTrack
     isEqualToTrack:(SpotifyTrack *)secondTrack {
    if (firstTrack == nil || secondTrack == nil) {
        return NO;
    }
    if (firstTrack.remoteType != SpotifyTrackRemoteTypeNone ||
        secondTrack.remoteType != SpotifyTrackRemoteTypeNone) {
        return firstTrack.remoteType == secondTrack.remoteType &&
               firstTrack.remoteID == secondTrack.remoteID;
    }
    return [firstTrack.title isEqualToString:secondTrack.title] &&
           [firstTrack.artist isEqualToString:secondTrack.artist] &&
           firstTrack.durationSeconds == secondTrack.durationSeconds;
}

@end
