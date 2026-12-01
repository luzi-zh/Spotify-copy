//
//  SpotifySearchResultsViewController.m
//  Spotify
//

#import "SpotifySearchResultsViewController.h"
#import "SpotifyContentCopy.h"
#import "SpotifyDemoData.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyNowPlayingViewController.h"
#import "SpotifyPlaylistDetailViewController.h"
#import "SpotifySearchHistoryStore.h"
#import "SpotifySearchService.h"
#import "SpotifySearchResultsView.h"
#import "SpotifyTheme.h"

@interface SpotifySearchResultsViewController ()

@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSArray<SpotifySearchResult *> *results;
@property (nonatomic, strong) SpotifySearchResultsView *contentView;
@property (nonatomic, strong) SpotifySearchService *searchService;

@end

@implementation SpotifySearchResultsViewController

- (instancetype)initWithQuery:(NSString *)query {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _query = [query copy];
        _results = @[];
        self.modalPresentationStyle = UIModalPresentationFullScreen;
        self.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
    }
    return self;
}

- (void)loadView {
    self.contentView =
        [[SpotifySearchResultsView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self bindActions];

    [[SpotifySearchHistoryStore sharedStore] addQuery:self.query];
    [self observePlayback];
    [self refreshPlaybackUI];
    [self fetchSearchResults];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.searchService cancel];
}

- (void)dealloc {
    [self.searchService cancel];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.backBlock = ^{
        [weakSelf closeResults];
    };
    self.contentView.retryBlock = ^{
        [weakSelf fetchSearchResults];
    };
    self.contentView.resultSelectedBlock = ^(SpotifySearchResult *result) {
        [weakSelf handleResult:result];
    };
    self.contentView.openPlayerBlock = ^{
        [weakSelf openPlayer];
    };
    self.contentView.playToggledBlock = ^{
        [[SpotifyPlaybackManager sharedManager] togglePlayback];
        [weakSelf refreshPlaybackUI];
    };
    self.contentView.likeToggledBlock = ^{
        [[SpotifyPlaybackManager sharedManager] toggleCurrentTrackLike];
        [weakSelf refreshPlaybackUI];
    };
}

- (void)fetchSearchResults {
    [self.contentView configureWithQuery:self.query results:@[]];
    [self.contentView setLoading:YES];
    self.searchService = [[SpotifySearchService alloc] init];
    __weak typeof(self) weakSelf = self;
    [self.searchService searchWithKeywords:self.query
                                completion:^(NSArray<SpotifySearchResult *> *results,
                                             NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        if (!error) {
            self.results = results ?: @[];
            [self.contentView configureWithQuery:self.query results:self.results];
            return;
        }

        if ([SpotifyDemoData isEnabled]) {
            self.results = [SpotifyDemoData searchResultsMatchingQuery:self.query];
            [self.contentView configureWithQuery:self.query results:self.results];
            return;
        }

        self.results = @[];
        [self.contentView showErrorWithTitle:SpotifyCopySearchErrorTitle
                                     message:error.localizedDescription ?: SpotifyCopySearchErrorMessage];
    }];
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
    [self.contentView updatePlaybackProgress:[SpotifyPlaybackManager sharedManager].progress];
}

- (void)refreshPlaybackUI {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView updatePlaybackWithTrack:manager.currentTrack
                                    isPlaying:manager.isPlaying
                                        liked:[manager isCurrentTrackLiked]
                                 trialPreview:manager.isCurrentTrackTrialPreview
                                     progress:manager.progress];
}

- (void)closeResults {
    if (self.dismissedBlock) {
        self.dismissedBlock();
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handleResult:(SpotifySearchResult *)result {
    UISelectionFeedbackGenerator *feedback =
        [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];

    if (result.kind == SpotifySearchResultKindTrack) {
        [self playTrack:result.track];
        return;
    }

    if (self.presentedViewController) {
        return;
    }
    SpotifyPlaylistDetailViewController *detail =
        [[SpotifyPlaylistDetailViewController alloc]
            initWithCollection:result.track];
    [self presentViewController:detail animated:YES completion:nil];
}

- (void)playTrack:(SpotifyTrack *)track {
    NSMutableArray<SpotifyTrack *> *queue = [NSMutableArray array];
    for (SpotifySearchResult *item in self.results) {
        if (item.kind == SpotifySearchResultKindTrack &&
            ![queue containsObject:item.track]) {
            [queue addObject:item.track];
        }
    }
    if (![queue containsObject:track]) {
        [queue insertObject:track atIndex:0];
    }
    [[SpotifyPlaybackManager sharedManager] playTrack:track inQueue:queue];
    [self.contentView showMessage:
        [NSString stringWithFormat:@"正在播放 · %@", track.title]];
}

- (void)openPlayer {
    if (self.presentedViewController) {
        return;
    }
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    if (!manager.currentTrack) {
        return;
    }
    SpotifyNowPlayingViewController *player =
        [[SpotifyNowPlayingViewController alloc] initWithTracks:manager.queue
                                                     startIndex:manager.currentIndex];
    [self presentViewController:player animated:YES completion:nil];
}

@end
