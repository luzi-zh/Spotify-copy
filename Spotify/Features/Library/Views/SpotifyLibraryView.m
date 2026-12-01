//
//  SpotifyLibraryView.m
//  Spotify
//

#import "SpotifyLibraryView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyEmptyStateView.h"
#import "SpotifyFilterPill.h"
#import "SpotifyLibraryModel.h"
#import "SpotifyLibraryRowView.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifySessionManager.h"
#import "SpotifyTheme.h"
#import "SpotifyUserPlaylistStore.h"
#import <Masonry/Masonry.h>

@interface SpotifyLibraryView ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@property (nonatomic, strong) SpotifyLibraryModel *model;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIStackView *rowsStack;
@property (nonatomic, strong) NSMutableArray<SpotifyFilterPill *> *filterPills;
@property (nonatomic, strong) NSArray<NSArray<SpotifyTrack *> *> *libraryGroups;
@property (nonatomic, strong) NSArray<NSArray<NSString *> *> *subtitleGroups;
@property (nonatomic, strong) UILabel *sortLabel;
@property (nonatomic, strong) SpotifyUserPlaylistStore *userPlaylistStore;
@property (nonatomic, assign) NSInteger selectedFilterIndex;
@property (nonatomic, assign) BOOL sortsAlphabetically;

@end

@implementation SpotifyLibraryView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userPlaylistStore = [SpotifyUserPlaylistStore sharedStore];
        [self createContent];
        [self buildInterface];
        [self rebuildRows];
        [[NSNotificationCenter defaultCenter]
            addObserver:self
               selector:@selector(userPlaylistsDidChange:)
                   name:SpotifyUserPlaylistsDidChangeNotification
                 object:nil];
        [[NSNotificationCenter defaultCenter]
            addObserver:self
               selector:@selector(playbackLibraryDidChange:)
                   name:SpotifyPlaybackLibraryDidChangeNotification
                 object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)createContent {
    _filterPills = [NSMutableArray array];
    _selectedFilterIndex = 0;

    self.model = [[SpotifyLibraryModel alloc] init];
    _libraryGroups = self.model.libraryGroups;
    _subtitleGroups = self.model.subtitleGroups;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    self.scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    self.scrollView.showsVerticalScrollIndicator = NO;
    self.scrollView.alwaysBounceVertical = YES;
    self.scrollView.contentInsetAdjustmentBehavior =
        UIScrollViewContentInsetAdjustmentNever;
    [self addSubview:self.scrollView];

    self.refreshControl = [[UIRefreshControl alloc] init];
    self.refreshControl.tintColor = [SpotifyTheme primaryText];
    [self.refreshControl addTarget:self
                            action:@selector(refreshControlChanged:)
                  forControlEvents:UIControlEventValueChanged];
    self.scrollView.refreshControl = self.refreshControl;

    UIView *contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self.scrollView addSubview:contentView];

    UIStackView *contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 18.0;
    [contentView addSubview:contentStack];

    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];
    [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(20.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.bottom.equalTo(contentView).offset(-30.0);
    }];

    UIView *headerView = [self makeHeaderView];
    [contentStack addArrangedSubview:headerView];

    UIScrollView *filterScrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    filterScrollView.showsHorizontalScrollIndicator = NO;
    UIStackView *filterStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    filterStack.axis = UILayoutConstraintAxisHorizontal;
    filterStack.spacing = 8.0;
    [filterScrollView addSubview:filterStack];

    NSArray<NSString *> *filterTitles = self.model.filterTitles;
    for (NSInteger index = 0; index < filterTitles.count; index++) {
        SpotifyFilterPill *pill = [[SpotifyFilterPill alloc] initWithTitle:filterTitles[index]];
        pill.tag = index;
        pill.selected = index == 0;
        [pill addTarget:self
                 action:@selector(filterTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [filterStack addArrangedSubview:pill];
        [self.filterPills addObject:pill];
    }
    [contentStack addArrangedSubview:filterScrollView];

    UIView *sortView = [self makeSortView];
    [contentStack addArrangedSubview:sortView];

    _rowsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _rowsStack.axis = UILayoutConstraintAxisVertical;
    _rowsStack.spacing = 0.0;
    [contentStack addArrangedSubview:_rowsStack];

    [contentStack setCustomSpacing:17.0 afterView:headerView];
    [contentStack setCustomSpacing:20.0 afterView:filterScrollView];
    [contentStack setCustomSpacing:8.0 afterView:sortView];

    [headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(44.0);
    }];
    [filterScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(34.0);
    }];
    [sortView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(30.0);
    }];
    [filterStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.bottom.left.equalTo(filterScrollView);
        make.height.equalTo(filterScrollView);
        make.right.equalTo(filterScrollView);
    }];
}

- (UIView *)makeHeaderView {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"音乐库";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:30.0 weight:UIFontWeightHeavy];
    [container addSubview:titleLabel];

    self.subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.subtitleLabel.textColor = [SpotifyTheme secondaryText];
    self.subtitleLabel.font =
        [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightRegular];
    self.subtitleLabel.hidden = YES;
    [container addSubview:self.subtitleLabel];

    UIButton *addButton = [UIButton buttonWithType:UIButtonTypeSystem];
    addButton.backgroundColor = [SpotifyTheme subtleSurface];
    addButton.layer.cornerRadius = 17.0;
    addButton.tintColor = [SpotifyTheme primaryText];
    [addButton setImage:[SpotifyTheme symbolNamed:@"plus"
                                             size:18.0
                                           weight:UIImageSymbolWeightSemibold]
               forState:UIControlStateNormal];
    addButton.accessibilityLabel = @"新建歌单";
    [addButton addTarget:self
                  action:@selector(addTapped:)
        forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:addButton];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.left.equalTo(container);
        make.right.lessThanOrEqualTo(addButton.mas_left).offset(-12.0);
        make.height.mas_equalTo(37.0);
    }];
    [self.subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(container);
        make.top.equalTo(titleLabel.mas_bottom).offset(1.0);
        make.right.lessThanOrEqualTo(addButton.mas_left).offset(-12.0);
        make.height.mas_equalTo(17.0);
    }];
    [addButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(container);
        make.centerY.equalTo(titleLabel);
        make.width.height.mas_equalTo(34.0);
    }];
    return container;
}

- (UIView *)makeSortView {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UIImageView *sortIcon = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"arrow.up.arrow.down" size:13.0 weight:UIImageSymbolWeightSemibold]];
    sortIcon.tintColor = [SpotifyTheme primaryText];
    [container addSubview:sortIcon];

    _sortLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _sortLabel.text = @"默认排序";
    _sortLabel.textColor = [SpotifyTheme primaryText];
    _sortLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    [container addSubview:_sortLabel];

    UIButton *sortButton = [UIButton buttonWithType:UIButtonTypeCustom];
    sortButton.backgroundColor = UIColor.clearColor;
    sortButton.accessibilityLabel = @"切换音乐库排序";
    sortButton.accessibilityValue = @"默认排序";
    [sortButton addTarget:self
                   action:@selector(sortTapped:)
         forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:sortButton];

    UIImageView *listIcon = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"rectangle.grid.1x2" size:18.0 weight:UIImageSymbolWeightRegular]];
    listIcon.tintColor = [SpotifyTheme secondaryText];
    [container addSubview:listIcon];

    [sortIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.width.height.mas_equalTo(16.0);
    }];
    [_sortLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(sortIcon.mas_right).offset(6.0);
        make.centerY.equalTo(container);
    }];
    [sortButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.bottom.equalTo(container);
        make.right.equalTo(listIcon.mas_left).offset(-8.0);
    }];
    [listIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
        make.width.height.mas_equalTo(24.0);
    }];
    return container;
}

- (void)rebuildRows {
    for (UIView *view in self.rowsStack.arrangedSubviews.copy) {
        [self.rowsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    if (self.libraryGroups.count <= self.selectedFilterIndex ||
        self.subtitleGroups.count <= self.selectedFilterIndex) {
        return;
    }
    NSMutableArray<SpotifyTrack *> *tracks =
        [self.libraryGroups[self.selectedFilterIndex] mutableCopy];
    NSMutableArray<NSString *> *subtitles =
        [self.subtitleGroups[self.selectedFilterIndex] mutableCopy];
    SpotifyPlaybackManager *playback = [SpotifyPlaybackManager sharedManager];
    NSUInteger likedCount = playback.likedTracks.count;
    NSUInteger recentCount = playback.recentTracks.count;
    if (self.selectedFilterIndex == 0) {
        SpotifyTrack *likedTrack = [[SpotifyTrack alloc]
            initWithTitle:@"喜欢的音乐"
                   artist:playback.likedTracksSourceDescription
             artworkTitle:@"喜欢"
        artworkURLString:nil
             paletteIndex:5
          durationSeconds:0
               remoteType:SpotifyTrackRemoteTypeNone
                 remoteID:0
            remoteSongID:0
                itemCount:(NSInteger)likedCount
          localIdentifier:SpotifyLocalCollectionIDLikedMusic
                  albumID:0
               albumTitle:nil
                     demo:NO];
        SpotifyTrack *recentTrack = [[SpotifyTrack alloc]
            initWithTitle:@"最近播放"
                   artist:@"你的收听记录"
             artworkTitle:@"最近"
        artworkURLString:nil
             paletteIndex:8
          durationSeconds:0
               remoteType:SpotifyTrackRemoteTypeNone
                 remoteID:0
            remoteSongID:0
                itemCount:(NSInteger)recentCount
          localIdentifier:SpotifyLocalCollectionIDRecentPlays
                  albumID:0
               albumTitle:nil
                     demo:NO];
        NSArray<NSString *> *localSubtitles = @[
            [NSString stringWithFormat:@"%@ · %lu 首歌曲",
             playback.likedTracksSourceDescription,
             (unsigned long)likedCount],
            [NSString stringWithFormat:@"本机记录 · %lu 首歌曲",
             (unsigned long)recentCount]
        ];
        NSArray<SpotifyTrack *> *localTracks = @[likedTrack, recentTrack];
        for (NSInteger localIndex = 0; localIndex < localTracks.count; localIndex++) {
            SpotifyTrack *localTrack = localTracks[(NSUInteger)localIndex];
            NSUInteger existingIndex = NSNotFound;
            for (NSInteger index = 0; index < tracks.count; index++) {
                if ([tracks[index].stableIdentifier isEqualToString:localTrack.stableIdentifier]) {
                    existingIndex = (NSUInteger)index;
                    break;
                }
            }
            if (existingIndex == NSNotFound) {
                [tracks insertObject:localTrack atIndex:(NSUInteger)localIndex];
                [subtitles insertObject:localSubtitles[(NSUInteger)localIndex]
                                atIndex:(NSUInteger)localIndex];
            } else {
                tracks[existingIndex] = localTrack;
                subtitles[existingIndex] = localSubtitles[(NSUInteger)localIndex];
            }
        }

        NSArray<SpotifyTrack *> *userPlaylists = self.userPlaylistStore.playlists;
        NSInteger insertionIndex = (NSInteger)localTracks.count;
        for (SpotifyTrack *playlist in userPlaylists) {
            BOOL exists = NO;
            for (SpotifyTrack *existingTrack in tracks) {
                if ([existingTrack.stableIdentifier isEqualToString:playlist.stableIdentifier]) {
                    exists = YES;
                    break;
                }
            }
            if (!exists) {
                [tracks insertObject:playlist atIndex:(NSUInteger)insertionIndex];
                [subtitles insertObject:[NSString stringWithFormat:@"自建歌单 · %ld 首歌曲",
                                         (long)playlist.itemCount]
                                atIndex:(NSUInteger)insertionIndex];
                insertionIndex++;
            }
        }
    }

    NSArray<NSNumber *> *indices =
        [self sortedIndicesForTracks:tracks];
    NSMutableArray<SpotifyTrack *> *displayTracks = [NSMutableArray array];
    NSMutableArray<NSString *> *displaySubtitles = [NSMutableArray array];
    for (NSNumber *indexNumber in indices) {
        NSInteger index = indexNumber.integerValue;
        [displayTracks addObject:tracks[index]];
        [displaySubtitles addObject:subtitles[index]];
    }

    if (displayTracks.count == 0) {
        [self addEmptyStateForSelectedFilter];
        return;
    }

    for (NSInteger index = 0; index < displayTracks.count; index++) {
        SpotifyLibraryRowView *row = [[SpotifyLibraryRowView alloc] initWithFrame:CGRectZero];
        [row configureWithTrack:displayTracks[index]
                       subtitle:displaySubtitles[index]];
        [row addTarget:self
                action:@selector(rowTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [self.rowsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(76.0);
        }];
    }
}

- (void)addEmptyStateForSelectedFilter {
    NSString *symbol = @"music.note.list";
    NSString *title = SpotifyCopyLibraryEmptyPlaylistsTitle;
    NSString *message = SpotifyCopyLibraryEmptyPlaylistsMessage;
    if (self.selectedFilterIndex == 1) {
        symbol = @"person.2.fill";
        title = SpotifyCopyLibraryEmptyArtistsTitle;
        message = SpotifyCopyLibraryEmptyArtistsMessage;
    } else if (self.selectedFilterIndex == 2) {
        symbol = @"opticaldisc";
        title = SpotifyCopyLibraryEmptyAlbumsTitle;
        message = SpotifyCopyLibraryEmptyAlbumsMessage;
    } else if (self.selectedFilterIndex == 3) {
        symbol = @"mic.fill";
        title = SpotifyCopyLibraryEmptyPodcastsTitle;
        message = SpotifyCopyLibraryEmptyPodcastsMessage;
    }
    SpotifyEmptyStateView *emptyView =
        [[SpotifyEmptyStateView alloc] initWithSymbolName:symbol
                                                    title:title
                                                  message:message
                                              actionTitle:SpotifyCopyRetryAction];
    __weak typeof(self) weakSelf = self;
    emptyView.actionBlock = ^{
        if (weakSelf.refreshRequestedBlock) {
            weakSelf.refreshRequestedBlock();
        }
    };
    [self.rowsStack addArrangedSubview:emptyView];
    [emptyView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(164.0);
    }];
}

- (NSArray<NSNumber *> *)sortedIndicesForTracks:(NSArray<SpotifyTrack *> *)tracks {
    NSMutableArray<NSNumber *> *indices = [NSMutableArray array];
    for (NSInteger index = 0; index < tracks.count; index++) {
        [indices addObject:@(index)];
    }
    if (self.sortsAlphabetically) {
        [indices sortUsingComparator:^NSComparisonResult(NSNumber *firstNumber,
                                                         NSNumber *secondNumber) {
            SpotifyTrack *first = tracks[firstNumber.integerValue];
            SpotifyTrack *second = tracks[secondNumber.integerValue];
            return [first.title localizedStandardCompare:second.title];
        }];
    }
    return indices;
}

- (void)filterTapped:(SpotifyFilterPill *)sender {
    self.selectedFilterIndex = sender.tag;
    for (SpotifyFilterPill *pill in self.filterPills) {
        pill.selected = pill == sender;
    }
    self.sortLabel.text = self.sortsAlphabetically ? @"按名称" : @"默认排序";
    [self rebuildRows];
}

- (void)sortTapped:(UIButton *)sender {
    self.sortsAlphabetically = !self.sortsAlphabetically;
    self.sortLabel.text =
        self.sortsAlphabetically ? @"按名称" : @"默认排序";
    sender.accessibilityValue = self.sortLabel.text;
    [self rebuildRows];
    UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
    if (self.actionBlock) {
        self.actionBlock(self.sortsAlphabetically
            ? @"音乐库已按名称排序"
            : @"音乐库已恢复默认排序");
    }
}

- (void)rowTapped:(SpotifyLibraryRowView *)sender {
    if (self.collectionSelectedBlock) {
        self.collectionSelectedBlock(sender.track);
    }
}

- (void)addTapped:(UIButton *)sender {
    if (self.createPlaylistBlock) {
        self.createPlaylistBlock();
        return;
    }
    if (self.actionBlock) {
        self.actionBlock(@"新建歌单");
    }
}

- (void)applyLibraryModel:(SpotifyLibraryModel *)model {
    self.model = model;
    self.libraryGroups = model.libraryGroups;
    self.subtitleGroups = model.subtitleGroups;
    [self rebuildRows];
}

- (void)updateConnectionStatus:(BOOL)connected {
    if (!connected) {
        self.subtitleLabel.hidden = NO;
        self.subtitleLabel.text = @"离线内容";
        return;
    }
    if ([SpotifySessionManager sharedManager].hasRemoteAccount) {
        self.subtitleLabel.hidden = NO;
        self.subtitleLabel.text = @"已同步网易云账号";
    } else {
        self.subtitleLabel.hidden = YES;
        self.subtitleLabel.text = nil;
    }
}

- (void)endRefreshing {
    [self.refreshControl endRefreshing];
}

- (void)refreshControlChanged:(UIRefreshControl *)sender {
    if (self.refreshRequestedBlock) {
        self.refreshRequestedBlock();
    }
}

- (void)userPlaylistsDidChange:(NSNotification *)notification {
    self.selectedFilterIndex = 0;
    for (SpotifyFilterPill *pill in self.filterPills) {
        pill.selected = pill.tag == 0;
    }
    self.sortLabel.text = self.sortsAlphabetically ? @"按名称" : @"默认排序";
    [self rebuildRows];
}

- (void)playbackLibraryDidChange:(NSNotification *)notification {
    [self rebuildRows];
}

@end
