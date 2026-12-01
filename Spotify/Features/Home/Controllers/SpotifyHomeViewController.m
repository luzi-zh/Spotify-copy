//
//  SpotifyHomeViewController.m
//  Spotify
//

#import "SpotifyHomeViewController.h"
#import "SpotifyContentCopy.h"
#import "SpotifyHomeFeedModel.h"
#import "SpotifyHomeFeedService.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifySessionManager.h"

@interface SpotifyHomeViewController ()

@property (nonatomic, strong, readwrite) SpotifyHomeView *contentView;
@property (nonatomic, strong) SpotifyHomeFeedService *feedService;
@property (nonatomic, assign) BOOL didPlayEntranceAnimation;
@property (nonatomic, assign) BOOL isFetchingFeed;
@property (nonatomic, assign) BOOL didReportConnectionError;

@end

@implementation SpotifyHomeViewController

- (void)loadView {
    self.contentView = [[SpotifyHomeView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
    [self bindCallbacks];
    [self observeSession];
    [self observeListeningHistory];
    [self refreshAccountInfo];
    [self refreshListeningHistory];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self fetchRemoteFeedBypassingCache:NO];
}

- (void)dealloc {
    [self.feedService cancel];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)observeSession {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(sessionDidChange:)
                                                 name:SpotifySessionDidChangeNotification
                                               object:nil];
}

- (void)observeListeningHistory {
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(listeningHistoryDidChange:)
                   name:SpotifyPlaybackLibraryDidChangeNotification
                 object:nil];
}

- (void)sessionDidChange:(NSNotification *)notification {
    [self refreshAccountInfo];
}

- (void)refreshAccountInfo {
    SpotifySessionManager *session = [SpotifySessionManager sharedManager];
    [self.contentView updateAccountName:session.displayName
                                isGuest:session.isGuest
                            avatarImage:session.customAvatarImage
                        avatarURLString:session.avatarURLString];
}

- (void)listeningHistoryDidChange:(NSNotification *)notification {
    [self refreshListeningHistory];
}

- (void)refreshListeningHistory {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView updateRecentTracks:manager.recentTracks];
}

- (void)bindCallbacks {
    __weak typeof(self) weakSelf = self;
    self.contentView.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        if (weakSelf.collectionSelectedBlock) {
            weakSelf.collectionSelectedBlock(collection);
        }
    };
    self.contentView.actionBlock = ^(NSString *message) {
        if (weakSelf.actionBlock) {
            weakSelf.actionBlock(message);
        }
    };
    self.contentView.profileSelectedBlock = ^{
        if (weakSelf.profileSelectedBlock) {
            weakSelf.profileSelectedBlock();
        }
    };
    self.contentView.searchSelectedBlock = ^{
        if (weakSelf.searchSelectedBlock) {
            weakSelf.searchSelectedBlock();
        }
    };
    self.contentView.searchKeywordSelectedBlock = ^(NSString *keyword) {
        if (weakSelf.searchKeywordSelectedBlock) {
            weakSelf.searchKeywordSelectedBlock(keyword);
        }
    };
    self.contentView.refreshRequestedBlock = ^{
        [weakSelf fetchRemoteFeedBypassingCache:YES];
    };
}

- (void)fetchRemoteFeedBypassingCache:(BOOL)bypassCache {
    if (self.isFetchingFeed) {
        [self.contentView endRefreshing];
        return;
    }
    self.isFetchingFeed = YES;
    if (!self.feedService) {
        self.feedService = [[SpotifyHomeFeedService alloc] init];
    }

    __weak typeof(self) weakSelf = self;
    [self.feedService fetchFeedBypassingCache:bypassCache
                                   completion:^(SpotifyHomeFeedModel *feed,
                                                NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.isFetchingFeed = NO;
        [self.contentView endRefreshing];
        if (feed) {
            self.didReportConnectionError = NO;
            [self.contentView applyFeedModel:feed];
            [self refreshListeningHistory];
            return;
        }
        if (bypassCache || !self.didReportConnectionError) {
            self.didReportConnectionError = YES;
            if (self.actionBlock) {
                self.actionBlock(error.localizedDescription ?: SpotifyCopyHomeOfflineToast);
            }
        }
    }];
}

- (void)updateGreeting {
    [self.contentView updateGreeting];
}

- (void)playEntranceAnimationIfNeeded {
    if (self.didPlayEntranceAnimation) {
        return;
    }
    self.didPlayEntranceAnimation = YES;
    [self.contentView playEntranceAnimation];
}

#if DEBUG
- (void)debugApplyFilterAtIndex:(NSInteger)index {
    [self.contentView debugApplyFilterAtIndex:index];
}

- (void)debugScrollMadeForYouShelfToEnd {
    [self.contentView debugScrollMadeForYouShelfToEnd];
}
#endif

@end
