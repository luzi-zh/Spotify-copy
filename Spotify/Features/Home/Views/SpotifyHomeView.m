//
//  SpotifyHomeView.m
//  Spotify
//

#import "SpotifyHomeView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyHomeFeedModel.h"
#import "SpotifyFeaturedMixView.h"
#import "SpotifyHomeHeaderView.h"
#import "SpotifyFilterPill.h"
#import "SpotifyQuickActionView.h"
#import "SpotifySceneCardView.h"
#import "SpotifySectionHeaderView.h"
#import "SpotifyShelfView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyHomeView ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@property (nonatomic, strong) SpotifyHomeFeedModel *feedModel;
@property (nonatomic, strong) SpotifyHomeHeaderView *headerView;
@property (nonatomic, strong) SpotifyFeaturedMixView *featuredMixView;
@property (nonatomic, strong) UIStackView *quickActionsSection;
@property (nonatomic, strong) UIStackView *categorySection;
@property (nonatomic, strong) UIStackView *categoryCardsStack;
@property (nonatomic, strong) SpotifyShelfView *madeForYouShelf;
@property (nonatomic, strong) SpotifyShelfView *recentShelf;
@property (nonatomic, strong) SpotifyShelfView *podcastShelf;
@property (nonatomic, strong) SpotifyShelfView *podcastEpisodeShelf;
@property (nonatomic, strong) SpotifyShelfView *weeklyReleaseShelf;
@property (nonatomic, strong) NSMutableArray<UIView *> *entranceViews;
@property (nonatomic, strong) NSMutableArray<SpotifyFilterPill *> *filterPills;
@property (nonatomic, copy) NSArray<SpotifyHomeCategory *> *sceneCategories;
@property (nonatomic, assign) NSInteger selectedFilterIndex;

@end

@implementation SpotifyHomeView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.feedModel = [[SpotifyHomeFeedModel alloc] init];
        self.entranceViews = [NSMutableArray array];
        [self buildInterface];
        [self updateGreeting];
    }
    return self;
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
    contentStack.spacing = 22.0;
    [contentView addSubview:contentStack];

    [self.scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.scrollView);
        make.width.equalTo(self.scrollView);
    }];
    [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(14.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.bottom.equalTo(contentView).offset(-28.0);
    }];

    [self buildSectionsWithStack:contentStack];
}

- (void)buildSectionsWithStack:(UIStackView *)contentStack {
    __weak typeof(self) weakSelf = self;

    self.headerView = [[SpotifyHomeHeaderView alloc] initWithFrame:CGRectZero];
    self.headerView.profileSelectedBlock = ^{
        if (weakSelf.profileSelectedBlock) {
            weakSelf.profileSelectedBlock();
        }
    };
    [contentStack addArrangedSubview:self.headerView];

    UIStackView *filterStack = [self makeFilterStack];
    [contentStack addArrangedSubview:filterStack];
    [contentStack setCustomSpacing:14.0 afterView:self.headerView];
    [contentStack setCustomSpacing:18.0 afterView:filterStack];

    self.featuredMixView =
        [[SpotifyFeaturedMixView alloc] initWithTrack:self.feedModel.featuredMix];
    self.featuredMixView.hidden = self.feedModel.featuredMix == nil;
    [self.featuredMixView addTarget:self
                             action:@selector(featuredMixTapped:)
                   forControlEvents:UIControlEventTouchUpInside];
    [contentStack addArrangedSubview:self.featuredMixView];
    [contentStack setCustomSpacing:16.0 afterView:self.featuredMixView];

    self.quickActionsSection = [self makeQuickActionsSection];
    [contentStack addArrangedSubview:self.quickActionsSection];
    [contentStack setCustomSpacing:24.0 afterView:self.quickActionsSection];

    self.madeForYouShelf =
        [[SpotifyShelfView alloc] initWithTitle:@"为你打造"
                                        tracks:self.feedModel.madeForYouTracks];
    [self.madeForYouShelf configureEmptyStateWithSymbolName:@"sparkles"
                                                      title:SpotifyCopyHomeEmptyRecommendationsTitle
                                                    message:SpotifyCopyHomeEmptyRecommendationsMessage];
    [self configureShelf:self.madeForYouShelf title:@"为你打造"];
    [contentStack addArrangedSubview:self.madeForYouShelf];
    [contentStack setCustomSpacing:24.0 afterView:self.madeForYouShelf];

    self.recentShelf =
        [[SpotifyShelfView alloc] initWithTitle:@"最近播放"
                                        tracks:@[]];
    [self.recentShelf configureEmptyStateWithSymbolName:@"clock.arrow.circlepath"
                                                  title:SpotifyCopyHomeEmptyRecentTitle
                                                message:SpotifyCopyHomeEmptyRecentMessage];
    [self configureShelf:self.recentShelf title:@"最近播放"];
    [contentStack addArrangedSubview:self.recentShelf];
    [contentStack setCustomSpacing:24.0 afterView:self.recentShelf];

    self.categorySection = [self makeCategorySection];
    [contentStack addArrangedSubview:self.categorySection];
    [contentStack setCustomSpacing:24.0 afterView:self.categorySection];

    self.podcastShelf =
        [[SpotifyShelfView alloc] initWithTitle:@"播客推荐"
                                        tracks:self.feedModel.podcastShows];
    [self.podcastShelf configureEmptyStateWithSymbolName:@"mic.fill"
                                                   title:SpotifyCopyHomeEmptyPodcastsTitle
                                                 message:SpotifyCopyHomeEmptyPodcastsMessage];
    [self configureShelf:self.podcastShelf title:@"播客推荐"];
    [contentStack addArrangedSubview:self.podcastShelf];
    [contentStack setCustomSpacing:24.0 afterView:self.podcastShelf];

    self.podcastEpisodeShelf =
        [[SpotifyShelfView alloc] initWithTitle:@"值得一听的单集"
                                        tracks:self.feedModel.podcastEpisodes];
    [self.podcastEpisodeShelf configureEmptyStateWithSymbolName:@"waveform"
                                                          title:SpotifyCopyHomeEmptyEpisodesTitle
                                                        message:SpotifyCopyHomeEmptyEpisodesMessage];
    [self configureShelf:self.podcastEpisodeShelf title:@"值得一听的单集"];
    [contentStack addArrangedSubview:self.podcastEpisodeShelf];
    [contentStack setCustomSpacing:24.0 afterView:self.podcastEpisodeShelf];

    self.weeklyReleaseShelf =
        [[SpotifyShelfView alloc] initWithTitle:@"本周新歌"
                                        tracks:self.feedModel.freshReleaseTracks];
    [self.weeklyReleaseShelf configureEmptyStateWithSymbolName:@"music.note"
                                                         title:SpotifyCopyHomeEmptyNewReleasesTitle
                                                       message:SpotifyCopyHomeEmptyNewReleasesMessage];
    [self configureShelf:self.weeklyReleaseShelf title:@"本周新歌"];
    [contentStack addArrangedSubview:self.weeklyReleaseShelf];

    [self.headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(72.0);
    }];
    [filterStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(34.0);
    }];
    [self.featuredMixView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(136.0);
    }];
    [self.madeForYouShelf mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(237.0);
    }];
    [self.recentShelf mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(237.0);
    }];
    [self.podcastShelf mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(237.0);
    }];
    [self.podcastEpisodeShelf mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(237.0);
    }];
    [self.weeklyReleaseShelf mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(237.0);
    }];

    [self.entranceViews addObjectsFromArray:@[
        self.headerView,
        filterStack,
        self.featuredMixView,
        self.quickActionsSection,
        self.categorySection,
        self.madeForYouShelf,
        self.recentShelf
    ]];
}

- (UIStackView *)makeQuickActionsSection {
    UIStackView *section = [[UIStackView alloc] initWithFrame:CGRectZero];
    section.axis = UILayoutConstraintAxisVertical;
    section.spacing = 0.0;

    UIStackView *actionsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    actionsStack.axis = UILayoutConstraintAxisHorizontal;
    actionsStack.distribution = UIStackViewDistributionFillEqually;
    actionsStack.spacing = 8.0;
    [section addArrangedSubview:actionsStack];

    NSArray<NSString *> *titles = @[@"私人电台", @"心情推荐", @"播客精选", @"分类探索"];
    NSArray<NSString *> *symbols = @[@"waveform", @"radio", @"mic.fill", @"square.grid.2x2"];
    NSArray<UIColor *> *accents = @[
        [SpotifyTheme primaryText],
        [SpotifyTheme primaryText],
        [SpotifyTheme primaryText],
        [SpotifyTheme primaryText]
    ];

    for (NSInteger index = 0; index < titles.count; index++) {
        SpotifyQuickActionView *action =
            [[SpotifyQuickActionView alloc] initWithTitle:titles[index]
                                                 subtitle:@""
                                               symbolName:symbols[index]
                                              accentColor:accents[index]];
        action.tag = index;
        [action addTarget:self
                   action:@selector(quickActionTapped:)
         forControlEvents:UIControlEventTouchUpInside];
        [actionsStack addArrangedSubview:action];
    }

    [actionsStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(44.0);
    }];
    return section;
}

- (UIStackView *)makeCategorySection {
    UIStackView *section = [[UIStackView alloc] initWithFrame:CGRectZero];
    section.axis = UILayoutConstraintAxisVertical;
    section.spacing = 10.0;

    SpotifySectionHeaderView *header =
        [[SpotifySectionHeaderView alloc] initWithTitle:@"按场景探索" showsSeeAll:NO];
    [section addArrangedSubview:header];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsHorizontalScrollIndicator = NO;
    scrollView.alwaysBounceHorizontal = YES;
    scrollView.decelerationRate = UIScrollViewDecelerationRateFast;
    scrollView.contentInset = UIEdgeInsetsMake(0.0, 0.0, 0.0, 20.0);
    [section addArrangedSubview:scrollView];

    UIStackView *cardsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    cardsStack.axis = UILayoutConstraintAxisHorizontal;
    cardsStack.spacing = 10.0;
    cardsStack.translatesAutoresizingMaskIntoConstraints = NO;
    [scrollView addSubview:cardsStack];

    self.categoryCardsStack = cardsStack;
    [self rebuildSceneCards];

    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(108.0);
    }];

    UILayoutGuide *contentGuide = scrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [cardsStack.leadingAnchor constraintEqualToAnchor:contentGuide.leadingAnchor],
        [cardsStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor],
        [cardsStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor],
        [cardsStack.trailingAnchor constraintEqualToAnchor:contentGuide.trailingAnchor],
        [cardsStack.heightAnchor constraintEqualToAnchor:frameGuide.heightAnchor]
    ]];
    return section;
}

- (void)rebuildSceneCards {
    for (UIView *view in self.categoryCardsStack.arrangedSubviews.copy) {
        [self.categoryCardsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    self.sceneCategories = self.feedModel.sceneCategories;
    for (SpotifyHomeCategory *category in self.sceneCategories) {
        SpotifySceneCardView *card =
            [[SpotifySceneCardView alloc] initWithCategory:category];
        [card addTarget:self
                 action:@selector(sceneCardTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [self.categoryCardsStack addArrangedSubview:card];
        [card mas_makeConstraints:^(MASConstraintMaker *make) {
            make.width.mas_equalTo(148.0);
        }];
    }
}

- (UIStackView *)makeFilterStack {
    UIStackView *stackView = [[UIStackView alloc] initWithFrame:CGRectZero];
    stackView.axis = UILayoutConstraintAxisHorizontal;
    stackView.alignment = UIStackViewAlignmentCenter;
    stackView.spacing = 8.0;
    self.filterPills = [NSMutableArray array];

    NSArray<NSString *> *titles = @[@"全部", @"音乐", @"播客", @"新歌"];
    for (NSInteger index = 0; index < titles.count; index++) {
        SpotifyFilterPill *pill = [[SpotifyFilterPill alloc] initWithTitle:titles[index]];
        pill.tag = index;
        pill.selected = index == 0;
        [pill addTarget:self
                 action:@selector(filterTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [stackView addArrangedSubview:pill];
        [self.filterPills addObject:pill];
    }

    UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
    [spacer setContentHuggingPriority:UILayoutPriorityDefaultLow
                      forAxis:UILayoutConstraintAxisHorizontal];
    [stackView addArrangedSubview:spacer];
    return stackView;
}

- (void)configureShelf:(SpotifyShelfView *)shelf title:(NSString *)title {
    __weak typeof(self) weakSelf = self;
    shelf.trackSelectedBlock = ^(SpotifyTrack *track) {
        [weakSelf submitCollection:track];
    };
    shelf.seeAllBlock = ^{
        if (weakSelf.actionBlock) {
            weakSelf.actionBlock([NSString stringWithFormat:@"正在显示全部：%@", title]);
        }
    };
}

- (void)updateGreeting {
    [self.headerView updateGreeting];
}

- (void)updateAccountName:(NSString *)displayName isGuest:(BOOL)isGuest {
    [self updateAccountName:displayName
                    isGuest:isGuest
                avatarImage:nil
            avatarURLString:nil];
}

- (void)updateAccountName:(NSString *)displayName
                  isGuest:(BOOL)isGuest
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString {
    [self.headerView updateDisplayName:displayName
                                isGuest:isGuest
                            avatarImage:avatarImage
                        avatarURLString:avatarURLString];
}

- (void)updateRecentTracks:(NSArray<SpotifyTrack *> *)tracks {
    [self.recentShelf updateTracks:tracks ?: @[]];
}

- (void)applyFeedModel:(SpotifyHomeFeedModel *)feedModel {
    self.feedModel = feedModel;
    [self rebuildSceneCards];
    [self.madeForYouShelf updateTracks:feedModel.madeForYouTracks];
    [self.podcastShelf updateTracks:feedModel.podcastShows];
    [self.podcastEpisodeShelf updateTracks:feedModel.podcastEpisodes];
    [self.weeklyReleaseShelf updateTracks:feedModel.freshReleaseTracks];
    [self applyFilterAtIndex:self.selectedFilterIndex animated:NO];
    [self.refreshControl endRefreshing];
}

- (void)endRefreshing {
    [self.refreshControl endRefreshing];
}

- (void)refreshControlChanged:(UIRefreshControl *)sender {
    if (self.refreshRequestedBlock) {
        self.refreshRequestedBlock();
    }
}

- (void)playEntranceAnimation {
    [self.entranceViews enumerateObjectsUsingBlock:^(UIView *view, NSUInteger index, BOOL *stop) {
        view.alpha = 0.0;
        view.transform = CGAffineTransformMakeTranslation(0.0, 6.0);
        [UIView animateWithDuration:0.24
                              delay:0.025 * index
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            view.alpha = 1.0;
            view.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];
}

- (void)submitCollection:(SpotifyTrack *)collection {
    if (self.collectionSelectedBlock) {
        self.collectionSelectedBlock(collection);
    }
}

- (void)featuredMixTapped:(SpotifyFeaturedMixView *)sender {
    if (sender.track != nil) {
        [self submitCollection:sender.track];
    }
}

- (void)quickActionTapped:(SpotifyQuickActionView *)sender {
    switch (sender.tag) {
        case 0:
            if (self.feedModel.featuredMix != nil) {
                [self submitCollection:self.feedModel.featuredMix];
            } else if (self.actionBlock) {
                self.actionBlock(SpotifyCopyNoPlayableContentToast);
            }
            break;
        case 1: {
            if (self.sceneCategories.count == 0) {
                break;
            }
            SpotifyHomeCategory *category =
                self.sceneCategories[arc4random_uniform((uint32_t)self.sceneCategories.count)];
            [self openSceneCategory:category];
            break;
        }
        case 2:
            if (self.feedModel.featuredPodcast != nil) {
                [self submitCollection:self.feedModel.featuredPodcast];
            } else if (self.actionBlock) {
                self.actionBlock(SpotifyCopyNoPlayableContentToast);
            }
            break;
        case 3:
            if (self.searchSelectedBlock) {
                self.searchSelectedBlock();
            } else if (self.actionBlock) {
                self.actionBlock(@"正在打开分类探索");
            }
            break;
        default:
            break;
    }
}

- (void)sceneCardTapped:(SpotifySceneCardView *)sender {
    [self openSceneCategory:sender.category];
}

- (void)openSceneCategory:(nullable SpotifyHomeCategory *)category {
    if (category == nil) {
        return;
    }
    if (category.collection != nil) {
        [self submitCollection:category.collection];
        return;
    }
    if (category.searchKeyword.length > 0 && self.searchKeywordSelectedBlock) {
        self.searchKeywordSelectedBlock(category.searchKeyword);
    } else if (self.searchSelectedBlock) {
        self.searchSelectedBlock();
    }
}

- (void)filterTapped:(SpotifyFilterPill *)sender {
    self.selectedFilterIndex = sender.tag;
    [self applyFilterAtIndex:sender.tag animated:YES];
}

- (void)applyFilterAtIndex:(NSInteger)index animated:(BOOL)animated {
    NSInteger safeIndex = MAX(0, MIN(3, index));
    self.selectedFilterIndex = safeIndex;
    for (SpotifyFilterPill *pill in self.filterPills) {
        pill.selected = pill.tag == safeIndex;
    }

    SpotifyTrack *featuredTrack = self.feedModel.featuredMix;
    if (safeIndex == 2) {
        featuredTrack = self.feedModel.featuredPodcast;
    } else if (safeIndex == 3) {
        featuredTrack = self.feedModel.featuredNewRelease;
    }
    [self.featuredMixView configureWithTrack:featuredTrack];

    BOOL showsPodcast = safeIndex == 0 || safeIndex == 2;
    BOOL showsMusic = safeIndex != 2;
    BOOL showsNewReleases = safeIndex == 0 || safeIndex == 3;
    BOOL showsRecent = safeIndex == 0 || safeIndex == 1;

    void (^updates)(void) = ^{
        self.featuredMixView.hidden = featuredTrack == nil;
        self.quickActionsSection.hidden = NO;
        self.categorySection.hidden = !showsMusic;
        self.madeForYouShelf.hidden = !showsMusic;
        self.recentShelf.hidden = !showsRecent;
        self.podcastShelf.hidden = !showsPodcast;
        self.podcastEpisodeShelf.hidden = !showsPodcast;
        self.weeklyReleaseShelf.hidden = !showsNewReleases;
        [self layoutIfNeeded];
    };

    if (!animated) {
        updates();
        return;
    }
    [UIView animateWithDuration:0.26
                          delay:0.0
                        options:UIViewAnimationOptionCurveEaseInOut |
                                UIViewAnimationOptionBeginFromCurrentState
                     animations:updates
                     completion:nil];
}

#if DEBUG
- (void)debugApplyFilterAtIndex:(NSInteger)index {
    [self applyFilterAtIndex:index animated:NO];
}

- (void)debugScrollMadeForYouShelfToEnd {
    [self.madeForYouShelf debugScrollToEnd];
}
#endif

@end
