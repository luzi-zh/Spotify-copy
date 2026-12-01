//
//  SpotifyQueueViewController.m
//  Spotify
//

#import "SpotifyQueueViewController.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyQueueView.h"
#import "SpotifyTheme.h"

@interface SpotifyQueueViewController ()

@property (nonatomic, strong) SpotifyQueueView *contentView;

@end

@implementation SpotifyQueueViewController

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        self.modalPresentationStyle = UIModalPresentationPageSheet;
    }
    return self;
}

- (void)loadView {
    self.contentView = [[SpotifyQueueView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [SpotifyTheme background];
    [self configureSheet];
    [self bindActions];
    [self observePlayback];
    [self refreshQueue];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self refreshQueue];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return [SpotifyTheme preferredStatusBarStyle];
}

- (void)configureSheet {
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = self.sheetPresentationController;
        sheet.detents = @[
            UISheetPresentationControllerDetent.mediumDetent,
            UISheetPresentationControllerDetent.largeDetent
        ];
        sheet.selectedDetentIdentifier = UISheetPresentationControllerDetentIdentifierMedium;
        sheet.prefersGrabberVisible = YES;
        sheet.preferredCornerRadius = 22.0;
    }
}

- (void)bindActions {
    __weak typeof(self) weakSelf = self;
    self.contentView.closeBlock = ^{
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    };
    self.contentView.shuffleBlock = ^{
        [[SpotifyPlaybackManager sharedManager] toggleShuffle];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
    };
    self.contentView.trackSelectedBlock = ^(NSInteger queueIndex) {
        [[SpotifyPlaybackManager sharedManager] playTrackAtIndex:queueIndex];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
    };
}

- (void)observePlayback {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(playbackStateChanged:)
                                                 name:SpotifyPlaybackStateDidChangeNotification
                                               object:nil];
}

- (void)playbackStateChanged:(NSNotification *)notification {
    [self refreshQueue];
}

- (void)refreshQueue {
    SpotifyPlaybackManager *manager = [SpotifyPlaybackManager sharedManager];
    [self.contentView reloadWithTracks:manager.queue
                          currentIndex:manager.currentIndex
                              isPlaying:manager.isPlaying
                         shuffleEnabled:manager.isShuffleEnabled];
}

@end
