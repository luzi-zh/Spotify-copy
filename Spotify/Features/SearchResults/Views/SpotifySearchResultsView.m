//
//  SpotifySearchResultsView.m
//  Spotify
//

#import "SpotifySearchResultsView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyEmptyStateView.h"
#import "SpotifyMiniPlayerView.h"
#import "SpotifySearchResultRowView.h"
#import "SpotifySearchResultsFilterBar.h"
#import "SpotifySearchResultsHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchResultsView ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) SpotifySearchResultsHeaderView *headerView;
@property (nonatomic, strong) SpotifySearchResultsFilterBar *filterBar;
@property (nonatomic, strong) SpotifyMiniPlayerView *miniPlayerView;
@property (nonatomic, strong) UIStackView *resultsStack;
@property (nonatomic, strong) SpotifyEmptyStateView *emptyStateView;
@property (nonatomic, copy) NSArray<SpotifySearchResult *> *allResults;
@property (nonatomic, strong, nullable) UILabel *toastLabel;

@end

@implementation SpotifySearchResultsView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.allResults = @[];
        [self buildInterface];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    _headerView =
        [[SpotifySearchResultsHeaderView alloc] initWithQuery:@""];
    [self addSubview:_headerView];
    __weak typeof(self) weakSelf = self;
    _headerView.backBlock = ^{
        if (weakSelf.backBlock) weakSelf.backBlock();
    };

    _filterBar =
        [[SpotifySearchResultsFilterBar alloc] initWithFrame:CGRectZero];
    _filterBar.filterSelectedBlock = ^(NSInteger index) {
        [weakSelf renderFilterAtIndex:index];
    };
    [self addSubview:_filterBar];

    _miniPlayerView =
        [[SpotifyMiniPlayerView alloc] initWithFrame:CGRectZero];
    _miniPlayerView.openPlayerBlock = ^{
        if (weakSelf.openPlayerBlock) weakSelf.openPlayerBlock();
    };
    _miniPlayerView.playToggledBlock = ^{
        if (weakSelf.playToggledBlock) weakSelf.playToggledBlock();
    };
    _miniPlayerView.likeToggledBlock = ^{
        if (weakSelf.likeToggledBlock) weakSelf.likeToggledBlock();
    };
    [self addSubview:_miniPlayerView];

    _scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _scrollView.showsVerticalScrollIndicator = NO;
    _scrollView.alwaysBounceVertical = YES;
    [self addSubview:_scrollView];

    _resultsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _resultsStack.axis = UILayoutConstraintAxisVertical;
    _resultsStack.spacing = 0.0;
    [_scrollView addSubview:_resultsStack];

    _emptyStateView =
        [[SpotifyEmptyStateView alloc] initWithSymbolName:@"magnifyingglass"
                                                    title:SpotifyCopySearchEmptyTitle
                                                  message:SpotifyCopySearchEmptyMessage
                                              actionTitle:nil];
    _emptyStateView.hidden = YES;
    _emptyStateView.actionBlock = ^{
        if (weakSelf.retryBlock) {
            weakSelf.retryBlock();
        }
    };
    [_scrollView addSubview:_emptyStateView];

    [_headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.mas_safeAreaLayoutGuideTop).offset(4.0);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.height.mas_equalTo(106.0);
    }];
    [_filterBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_headerView.mas_bottom).offset(8.0);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.height.mas_equalTo(34.0);
    }];
    [_scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_filterBar.mas_bottom).offset(8.0);
        make.left.right.equalTo(self);
        make.bottom.equalTo(_miniPlayerView.mas_top).offset(-4.0);
    }];
    [_miniPlayerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(8.0);
        make.right.equalTo(self).offset(-8.0);
        make.bottom.equalTo(self.mas_safeAreaLayoutGuideBottom).offset(-6.0);
        make.height.mas_equalTo(64.0);
    }];
    _resultsStack.translatesAutoresizingMaskIntoConstraints = NO;
    _emptyStateView.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *contentGuide = _scrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = _scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_resultsStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor],
        [_resultsStack.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor
                                                    constant:20.0],
        [_resultsStack.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor
                                                     constant:-20.0],
        [_resultsStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor
                                                   constant:-18.0],
        [_emptyStateView.topAnchor constraintEqualToAnchor:contentGuide.topAnchor
                                                  constant:36.0],
        [_emptyStateView.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor
                                                      constant:20.0],
        [_emptyStateView.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor
                                                       constant:-20.0],
        [_emptyStateView.heightAnchor constraintGreaterThanOrEqualToConstant:168.0]
    ]];
    [_emptyStateView.bottomAnchor constraintLessThanOrEqualToAnchor:
        contentGuide.bottomAnchor].active = YES;
}

- (void)configureWithQuery:(NSString *)query
                   results:(NSArray<SpotifySearchResult *> *)results {
    self.allResults = results;
    [self setLoading:NO];
    [self.headerView updateWithQuery:query];
    [self.filterBar selectFilterAtIndex:0];
    [self renderFilterAtIndex:0];
    [self setNeedsLayout];
}

- (void)setLoading:(BOOL)loading {
    if (!loading) {
        return;
    }
    for (UIView *view in self.resultsStack.arrangedSubviews.copy) {
        [self.resultsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.allResults = @[];
    self.resultsStack.hidden = YES;
    self.emptyStateView.hidden = NO;
    [self.emptyStateView configureWithSymbolName:@"magnifyingglass"
                                           title:@"正在从网易云音乐搜索…"
                                         message:nil
                                     actionTitle:nil];
    [self.headerView updateResultCount:0];
}

- (void)showErrorWithTitle:(NSString *)title message:(NSString *)message {
    for (UIView *view in self.resultsStack.arrangedSubviews.copy) {
        [self.resultsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    self.allResults = @[];
    self.resultsStack.hidden = YES;
    self.emptyStateView.hidden = NO;
    [self.emptyStateView configureWithSymbolName:@"wifi.exclamationmark"
                                           title:title
                                         message:message
                                     actionTitle:SpotifyCopyRetryAction];
    [self.headerView updateResultCount:0];
}

- (void)renderFilterAtIndex:(NSInteger)index {
    for (UIView *view in self.resultsStack.arrangedSubviews.copy) {
        [self.resultsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    NSMutableArray<SpotifySearchResult *> *visible = [NSMutableArray array];
    for (SpotifySearchResult *result in self.allResults) {
        if ([self result:result matchesFilterAtIndex:index]) {
            [visible addObject:result];
        }
    }

    [self.headerView updateResultCount:visible.count];
    self.emptyStateView.hidden = visible.count > 0;
    self.resultsStack.hidden = visible.count == 0;
    if (visible.count == 0) {
        [self.emptyStateView configureWithSymbolName:@"magnifyingglass"
                                               title:SpotifyCopySearchEmptyTitle
                                             message:SpotifyCopySearchEmptyMessage
                                         actionTitle:nil];
        return;
    }

    for (SpotifySearchResult *result in visible) {
        SpotifySearchResultRowView *row =
            [[SpotifySearchResultRowView alloc] initWithResult:result];
        [row addTarget:self
                action:@selector(resultTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [self.resultsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(62.0);
        }];
    }
}

- (BOOL)result:(SpotifySearchResult *)result
    matchesFilterAtIndex:(NSInteger)index {
    if (index == 0) {
        return YES;
    }
    if (index == 1) {
        return [result.typeTitle isEqualToString:@"歌曲"];
    }
    if (index == 2) {
        return [result.typeTitle isEqualToString:@"专辑"];
    }
    if (index == 3) {
        return [result.typeTitle isEqualToString:@"艺人"];
    }
    if (index == 4) {
        return [result.typeTitle isEqualToString:@"歌单"];
    }
    return [result.typeTitle containsString:@"播客"];
}

- (void)updatePlaybackWithTrack:(SpotifyTrack *)track
                        isPlaying:(BOOL)isPlaying
                           liked:(BOOL)liked
                        progress:(CGFloat)progress {
    [self updatePlaybackWithTrack:track
                        isPlaying:isPlaying
                            liked:liked
                     trialPreview:NO
                         progress:progress];
}

- (void)updatePlaybackWithTrack:(SpotifyTrack *)track
                        isPlaying:(BOOL)isPlaying
                           liked:(BOOL)liked
                    trialPreview:(BOOL)trialPreview
                        progress:(CGFloat)progress {
    self.miniPlayerView.hidden = track == nil;
    if (!track) {
        return;
    }
    [self.miniPlayerView configureWithTrack:track];
    [self.miniPlayerView setPlaying:isPlaying];
    [self.miniPlayerView setLiked:liked];
    [self.miniPlayerView setTrialPreview:trialPreview];
    [self.miniPlayerView setPlaybackProgress:progress];
}

- (void)updatePlaybackProgress:(CGFloat)progress {
    [self.miniPlayerView setPlaybackProgress:progress];
}

- (void)resultTapped:(SpotifySearchResultRowView *)sender {
    if (self.resultSelectedBlock) {
        self.resultSelectedBlock(sender.result);
    }
}

- (void)showMessage:(NSString *)message {
    [self.toastLabel removeFromSuperview];
    UILabel *toast = [[UILabel alloc] initWithFrame:CGRectZero];
    toast.backgroundColor = [SpotifyTheme elevatedSurface];
    toast.textColor = [SpotifyTheme primaryText];
    toast.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.layer.cornerRadius = 16.0;
    toast.layer.borderWidth = 0.5;
    toast.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
    toast.clipsToBounds = YES;
    toast.text = message;
    [self addSubview:toast];
    self.toastLabel = toast;

    [toast mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(self);
        make.bottom.equalTo(self.miniPlayerView.mas_top).offset(-10.0);
        make.height.mas_equalTo(34.0);
        make.width.mas_greaterThanOrEqualTo(140.0);
        make.width.mas_lessThanOrEqualTo(self.mas_width).offset(-40.0);
    }];
    toast.alpha = 0.0;
    [UIView animateWithDuration:0.18 animations:^{
        toast.alpha = 1.0;
    }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.7 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [UIView animateWithDuration:0.2 animations:^{
            toast.alpha = 0.0;
        } completion:^(BOOL finished) {
            [toast removeFromSuperview];
        }];
    });
}

@end
