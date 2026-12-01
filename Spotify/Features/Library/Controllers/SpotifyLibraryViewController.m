//
//  SpotifyLibraryViewController.m
//  Spotify
//

#import "SpotifyLibraryViewController.h"
#import "SpotifyContentCopy.h"
#import "SpotifyLibraryModel.h"
#import "SpotifyLibraryService.h"
#import "SpotifySessionManager.h"
#import "SpotifyUserPlaylistStore.h"

@interface SpotifyLibraryViewController ()

@property (nonatomic, strong, readwrite) SpotifyLibraryView *contentView;
@property (nonatomic, strong) SpotifyLibraryService *libraryService;
@property (nonatomic, assign) BOOL isFetchingLibrary;
@property (nonatomic, assign) BOOL needsRefreshAfterFetch;
@property (nonatomic, assign) BOOL didReportConnectionError;

@end

@implementation SpotifyLibraryViewController

- (void)loadView {
    self.contentView = [[SpotifyLibraryView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;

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
    self.contentView.createPlaylistBlock = ^{
        [weakSelf presentCreatePlaylist];
    };
    self.contentView.refreshRequestedBlock = ^{
        [weakSelf fetchRemoteLibraryBypassingCache:YES];
    };
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(sessionDidChange:)
               name:SpotifySessionDidChangeNotification
             object:nil];
    [self fetchRemoteLibraryBypassingCache:NO];
}

- (void)dealloc {
    [self.libraryService cancel];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)sessionDidChange:(NSNotification *)notification {
    [self fetchRemoteLibraryBypassingCache:YES];
}

- (void)fetchRemoteLibraryBypassingCache:(BOOL)bypassCache {
    if (self.isFetchingLibrary) {
        self.needsRefreshAfterFetch = YES;
        [self.contentView endRefreshing];
        return;
    }
    self.isFetchingLibrary = YES;
    if (!self.libraryService) {
        self.libraryService = [[SpotifyLibraryService alloc] init];
    }

    __weak typeof(self) weakSelf = self;
    [self.libraryService fetchLibraryBypassingCache:bypassCache
                                         completion:^(SpotifyLibraryModel *model,
                                                      NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.isFetchingLibrary = NO;
        [self.contentView endRefreshing];
        if (self.needsRefreshAfterFetch) {
            self.needsRefreshAfterFetch = NO;
            [self fetchRemoteLibraryBypassingCache:YES];
            return;
        }
        if (model) {
            self.didReportConnectionError = NO;
            [self.contentView applyLibraryModel:model];
            [self.contentView updateConnectionStatus:YES];
            return;
        }
        [self.contentView updateConnectionStatus:NO];
        if (bypassCache || !self.didReportConnectionError) {
            self.didReportConnectionError = YES;
            if (self.actionBlock) {
                self.actionBlock(error.localizedDescription ?: SpotifyCopyLibraryOfflineToast);
            }
        }
    }];
}

- (void)presentCreatePlaylist {
    if (self.presentedViewController) {
        return;
    }
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"新建歌单"
                                           message:@"为这份歌单取一个名字"
                                    preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"例如：周日清晨";
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
        textField.returnKeyType = UIReturnKeyDone;
        textField.accessibilityLabel = @"歌单名称";
    }];

    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"创建"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text;
        SpotifyTrack *playlist =
            [[SpotifyUserPlaylistStore sharedStore] addPlaylistNamed:name];
        if (!playlist) {
            if (weakSelf.actionBlock) {
                weakSelf.actionBlock(@"请先输入歌单名称");
            }
            return;
        }
        UINotificationFeedbackGenerator *feedback =
            [UINotificationFeedbackGenerator new];
        [feedback notificationOccurred:UINotificationFeedbackTypeSuccess];
        if (weakSelf.actionBlock) {
            weakSelf.actionBlock([NSString stringWithFormat:@"已创建歌单 · %@",
                                  playlist.title]);
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
