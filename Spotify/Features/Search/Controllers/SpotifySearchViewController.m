//
//  SpotifySearchViewController.m
//  Spotify
//

#import "SpotifySearchViewController.h"
#import "SpotifySearchDiscoveryService.h"
#import "SpotifySearchResultsViewController.h"
#import "SpotifySearchSuggestion.h"

@interface SpotifySearchViewController ()

@property (nonatomic, strong, readwrite) SpotifySearchView *contentView;
@property (nonatomic, strong) SpotifySearchDiscoveryService *discoveryService;
@property (nonatomic, strong, nullable) NSTimer *suggestionTimer;
@property (nonatomic, copy, nullable) NSString *pendingSuggestionQuery;
@property (nonatomic, assign) BOOL didReportDiscoveryError;

@end

@implementation SpotifySearchViewController

- (void)loadView {
    self.contentView = [[SpotifySearchView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
    self.discoveryService = [[SpotifySearchDiscoveryService alloc] init];

    __weak typeof(self) weakSelf = self;
    self.contentView.actionBlock = ^(NSString *message) {
        if (weakSelf.actionBlock) {
            weakSelf.actionBlock(message);
        }
    };
    self.contentView.collectionSelectedBlock = ^(SpotifyTrack *collection) {
        if (weakSelf.collectionSelectedBlock) {
            weakSelf.collectionSelectedBlock(collection);
        }
    };
    self.contentView.searchSubmittedBlock = ^(NSString *query) {
        [weakSelf presentSearchResultsForQuery:query];
    };
    self.contentView.searchQueryChangedBlock = ^(NSString *query) {
        [weakSelf scheduleSuggestionsForQuery:query];
    };
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self fetchHotSearches];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.suggestionTimer invalidate];
    self.suggestionTimer = nil;
    [self.discoveryService cancel];
}

- (void)dealloc {
    [self.suggestionTimer invalidate];
    [self.discoveryService cancel];
}

- (void)fetchHotSearches {
    __weak typeof(self) weakSelf = self;
    [self.discoveryService fetchHotSearchesWithCompletion:^(
        NSArray<SpotifySearchSuggestion *> *suggestions,
        NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        if (suggestions) {
            self.didReportDiscoveryError = NO;
            [self.contentView updateHotSearches:suggestions];
            return;
        }
        if (!self.didReportDiscoveryError) {
            self.didReportDiscoveryError = YES;
            if (self.actionBlock) {
                self.actionBlock(error.localizedDescription ?: @"网易云热搜加载失败，请检查网络后重试");
            }
        }
    }];
}

- (void)scheduleSuggestionsForQuery:(NSString *)query {
    [self.suggestionTimer invalidate];
    self.suggestionTimer = nil;
    NSString *trimmed = [query
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    self.pendingSuggestionQuery = trimmed;
    if (trimmed.length == 0) {
        [self.contentView updateSuggestions:@[]];
        return;
    }

    __weak typeof(self) weakSelf = self;
    self.suggestionTimer =
        [NSTimer scheduledTimerWithTimeInterval:0.28
                                        repeats:NO
                                          block:^(NSTimer *timer) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        NSString *requestQuery = [self.pendingSuggestionQuery copy];
        [self.discoveryService fetchSuggestionsForKeywords:requestQuery
                                               completion:^(
            NSArray<SpotifySearchSuggestion *> *suggestions,
            NSError *error) {
            __strong typeof(weakSelf) self = weakSelf;
            if (!self ||
                ![requestQuery isEqualToString:self.pendingSuggestionQuery ?: @""]) {
                return;
            }
            [self.contentView updateSuggestions:error ? @[] : suggestions ?: @[]];
        }];
    }];
}

- (void)presentSearchResultsForQuery:(NSString *)query {
    if (self.presentedViewController) {
        return;
    }
    SpotifySearchResultsViewController *results =
        [[SpotifySearchResultsViewController alloc] initWithQuery:query];
    __weak typeof(self) weakSelf = self;
    results.dismissedBlock = ^{
        [weakSelf.contentView resetSearchField];
    };
    [self presentViewController:results animated:YES completion:nil];
}

#if DEBUG
- (void)debugApplySearchQuery:(NSString *)query {
    [self.contentView debugApplySearchQuery:query];
}
#endif

@end
