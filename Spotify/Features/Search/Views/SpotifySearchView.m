//
//  SpotifySearchView.m
//  Spotify
//

#import "SpotifySearchView.h"
#import "SpotifyCategoryTile.h"
#import "SpotifyFilterPill.h"
#import "SpotifySearchCategoryModel.h"
#import "SpotifySearchHistoryStore.h"
#import "SpotifySearchPromptView.h"
#import "SpotifySearchSuggestion.h"
#import "SpotifySearchSuggestionRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchView () <UITextFieldDelegate>

@property (nonatomic, strong) UITextField *searchField;
@property (nonatomic, strong) UILabel *browseTitleLabel;
@property (nonatomic, strong) UIView *historySection;
@property (nonatomic, strong) UIButton *clearHistoryButton;
@property (nonatomic, strong) UIStackView *historyStack;
@property (nonatomic, strong) UIStackView *suggestionSection;
@property (nonatomic, strong) UIStackView *suggestionStack;
@property (nonatomic, strong) UIStackView *hotSearchSection;
@property (nonatomic, strong) UIStackView *hotSearchStack;
@property (nonatomic, strong) SpotifySearchPromptView *searchPromptView;
@property (nonatomic, strong) UIStackView *categoryStack;
@property (nonatomic, strong) SpotifySearchCategoryModel *model;
@property (nonatomic, strong) SpotifySearchHistoryStore *historyStore;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, id> *> *visibleCategories;
@property (nonatomic, copy) NSArray<SpotifySearchSuggestion *> *hotSearches;
@property (nonatomic, copy) NSArray<SpotifySearchSuggestion *> *suggestions;

@end

@implementation SpotifySearchView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.model = [[SpotifySearchCategoryModel alloc] init];
        self.historyStore = [SpotifySearchHistoryStore sharedStore];
        self.hotSearches = @[];
        self.suggestions = @[];
        [self buildInterface];
        [self rebuildContent];
        [[NSNotificationCenter defaultCenter]
            addObserver:self
               selector:@selector(searchHistoryDidChange:)
                   name:SpotifySearchHistoryDidChangeNotification
                 object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    scrollView.keyboardDismissMode =
        UIScrollViewKeyboardDismissModeInteractive;
    scrollView.contentInsetAdjustmentBehavior =
        UIScrollViewContentInsetAdjustmentNever;
    [self addSubview:scrollView];

    UIView *contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [scrollView addSubview:contentView];

    UIStackView *contentStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.alignment = UIStackViewAlignmentFill;
    contentStack.spacing = 18.0;
    [contentView addSubview:contentStack];

    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [contentView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(scrollView);
        make.width.equalTo(scrollView);
    }];
    [contentStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(contentView).offset(20.0);
        make.left.equalTo(contentView).offset(20.0);
        make.right.equalTo(contentView).offset(-20.0);
        make.bottom.equalTo(contentView).offset(-32.0);
    }];

    UIView *titleBlock = [self makeTitleBlock];
    [contentStack addArrangedSubview:titleBlock];

    UIView *searchBar = [self makeSearchBar];
    [contentStack addArrangedSubview:searchBar];

    _suggestionSection = [self makeSuggestionSection];
    [contentStack addArrangedSubview:_suggestionSection];

    _historySection = [self makeHistorySection];
    [contentStack addArrangedSubview:_historySection];

    _hotSearchSection = [self makeHotSearchSection];
    [contentStack addArrangedSubview:_hotSearchSection];

    _searchPromptView =
        [[SpotifySearchPromptView alloc] initWithFrame:CGRectZero];
    [_searchPromptView addTarget:self
                          action:@selector(searchPromptTapped:)
                forControlEvents:UIControlEventTouchUpInside];
    [contentStack addArrangedSubview:_searchPromptView];

    _browseTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _browseTitleLabel.text = @"浏览全部";
    _browseTitleLabel.textColor = [SpotifyTheme primaryText];
    _browseTitleLabel.font =
        [SpotifyTheme fontOfSize:22.0 weight:UIFontWeightBold];
    [contentStack addArrangedSubview:_browseTitleLabel];

    _categoryStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _categoryStack.axis = UILayoutConstraintAxisVertical;
    _categoryStack.spacing = 10.0;
    [contentStack addArrangedSubview:_categoryStack];

    [contentStack setCustomSpacing:16.0 afterView:titleBlock];
    [contentStack setCustomSpacing:18.0 afterView:searchBar];
    [contentStack setCustomSpacing:14.0 afterView:_suggestionSection];
    [contentStack setCustomSpacing:20.0 afterView:_historySection];
    [contentStack setCustomSpacing:22.0 afterView:_hotSearchSection];
    [contentStack setCustomSpacing:22.0 afterView:_searchPromptView];
    [contentStack setCustomSpacing:14.0 afterView:_browseTitleLabel];

    [titleBlock mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(40.0);
    }];
    [searchBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(48.0);
    }];
    [_historySection mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(70.0);
    }];
    [_searchPromptView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(68.0);
    }];
    [_browseTitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(29.0);
    }];
}

- (UIView *)makeTitleBlock {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"搜索";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:30.0 weight:UIFontWeightHeavy];
    [container addSubview:titleLabel];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(container);
    }];
    return container;
}

- (UIView *)makeHistorySection {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"最近搜索";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightSemibold];
    [container addSubview:titleLabel];

    _clearHistoryButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_clearHistoryButton setTitle:@"清除" forState:UIControlStateNormal];
    [_clearHistoryButton setTitleColor:[SpotifyTheme secondaryText]
                              forState:UIControlStateNormal];
    _clearHistoryButton.titleLabel.font =
        [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightSemibold];
    _clearHistoryButton.accessibilityLabel = @"清除最近搜索";
    [_clearHistoryButton addTarget:self
                            action:@selector(clearHistoryTapped:)
                  forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:_clearHistoryButton];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsHorizontalScrollIndicator = NO;
    scrollView.alwaysBounceHorizontal = YES;
    [container addSubview:scrollView];

    _historyStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _historyStack.axis = UILayoutConstraintAxisHorizontal;
    _historyStack.spacing = 8.0;
    [scrollView addSubview:_historyStack];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.equalTo(container);
        make.height.mas_equalTo(20.0);
    }];
    [_clearHistoryButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(container);
        make.centerY.equalTo(titleLabel);
        make.width.mas_equalTo(42.0);
        make.height.mas_equalTo(24.0);
    }];
    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(container);
        make.top.equalTo(titleLabel.mas_bottom).offset(7.0);
    }];
    _historyStack.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [_historyStack.leadingAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.leadingAnchor],
        [_historyStack.trailingAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.trailingAnchor],
        [_historyStack.topAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.topAnchor],
        [_historyStack.bottomAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.bottomAnchor],
        [_historyStack.heightAnchor constraintEqualToAnchor:
            scrollView.frameLayoutGuide.heightAnchor]
    ]];
    return container;
}

- (UIStackView *)makeSuggestionSection {
    UIStackView *section = [[UIStackView alloc] initWithFrame:CGRectZero];
    section.axis = UILayoutConstraintAxisVertical;
    section.alignment = UIStackViewAlignmentFill;
    section.spacing = 2.0;
    section.hidden = YES;

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"搜索建议";
    titleLabel.textColor = [SpotifyTheme secondaryText];
    titleLabel.font =
        [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    [section addArrangedSubview:titleLabel];

    self.suggestionStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    self.suggestionStack.axis = UILayoutConstraintAxisVertical;
    self.suggestionStack.spacing = 0.0;
    [section addArrangedSubview:self.suggestionStack];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(22.0);
    }];
    return section;
}

- (UIStackView *)makeHotSearchSection {
    UIStackView *section = [[UIStackView alloc] initWithFrame:CGRectZero];
    section.axis = UILayoutConstraintAxisVertical;
    section.alignment = UIStackViewAlignmentFill;
    section.spacing = 5.0;
    section.hidden = YES;

    UIStackView *header = [[UIStackView alloc] initWithFrame:CGRectZero];
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.spacing = 8.0;
    [section addArrangedSubview:header];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"热门搜索";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font =
        [SpotifyTheme fontOfSize:20.0 weight:UIFontWeightBold];
    [header addArrangedSubview:titleLabel];

    UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
    [spacer setContentHuggingPriority:UILayoutPriorityDefaultLow
                     forAxis:UILayoutConstraintAxisHorizontal];
    [header addArrangedSubview:spacer];

    self.hotSearchStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    self.hotSearchStack.axis = UILayoutConstraintAxisVertical;
    self.hotSearchStack.spacing = 0.0;
    [section addArrangedSubview:self.hotSearchStack];

    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.height.mas_equalTo(28.0);
    }];
    return section;
}

- (UIView *)makeSearchBar {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.backgroundColor = [SpotifyTheme elevatedSurface];
    container.layer.cornerRadius = 10.0;

    _searchField = [[UITextField alloc] initWithFrame:CGRectZero];
    _searchField.delegate = self;
    _searchField.textColor = [SpotifyTheme primaryText];
    _searchField.tintColor = [SpotifyTheme brandGreen];
    _searchField.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightRegular];
    _searchField.keyboardAppearance = UIKeyboardAppearanceDefault;
    _searchField.autocorrectionType = UITextAutocorrectionTypeNo;
    _searchField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    _searchField.returnKeyType = UIReturnKeySearch;
    _searchField.clearButtonMode = UITextFieldViewModeWhileEditing;
    _searchField.attributedPlaceholder =
        [[NSAttributedString alloc] initWithString:@"搜索歌曲、艺人或播客"
                                        attributes:@{
            NSForegroundColorAttributeName: [SpotifyTheme secondaryText],
            NSFontAttributeName:
                [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightRegular]
        }];
    [_searchField addTarget:self
                     action:@selector(searchTextChanged:)
           forControlEvents:UIControlEventEditingChanged];

    UIImageView *searchIcon = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"magnifyingglass"
                            size:18.0
                          weight:UIImageSymbolWeightSemibold]];
    searchIcon.tintColor = [SpotifyTheme primaryText];
    searchIcon.contentMode = UIViewContentModeCenter;

    UIView *leftView =
        [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 44.0, 48.0)];
    searchIcon.frame = CGRectMake(13.0, 14.0, 20.0, 20.0);
    [leftView addSubview:searchIcon];
    _searchField.leftView = leftView;
    _searchField.leftViewMode = UITextFieldViewModeAlways;

    UIView *rightPadding =
        [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 10.0, 48.0)];
    _searchField.rightView = rightPadding;
    _searchField.rightViewMode = UITextFieldViewModeAlways;

    [container addSubview:_searchField];
    [_searchField mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(container).offset(2.0);
        make.right.equalTo(container).offset(-4.0);
        make.top.bottom.equalTo(container);
    }];
    return container;
}

- (void)rebuildContent {
    for (UIView *view in self.categoryStack.arrangedSubviews.copy) {
        [self.categoryStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    NSString *query = [self currentQuery];
    NSArray<NSDictionary<NSString *, id> *> *visibleCategories =
        [self.model categoriesMatchingQuery:query];
    self.visibleCategories = visibleCategories;
    [self rebuildHistoryChips];

    BOOL searching = query.length > 0;
    self.historySection.hidden =
        searching || self.historyStore.queries.count == 0;
    self.suggestionSection.hidden =
        !searching || self.suggestions.count == 0;
    self.hotSearchSection.hidden =
        searching || self.hotSearches.count == 0;
    self.searchPromptView.hidden = !searching;

    if (!searching) {
        self.browseTitleLabel.hidden = NO;
        self.browseTitleLabel.text = @"浏览全部";
        self.categoryStack.hidden = NO;
        [self addCategoryRows:visibleCategories];
        return;
    }

    [self.searchPromptView updateWithQuery:query];
    if (visibleCategories.count > 0) {
        self.browseTitleLabel.hidden = NO;
        self.browseTitleLabel.text = @"相关分类";
        self.categoryStack.hidden = NO;
        [self addCategoryRows:visibleCategories];
    } else {
        self.browseTitleLabel.hidden = YES;
        self.categoryStack.hidden = YES;
    }
}

- (void)addCategoryRows:
    (NSArray<NSDictionary<NSString *, id> *> *)visibleCategories {
    for (NSInteger index = 0; index < visibleCategories.count; index += 2) {
        UIStackView *row = [[UIStackView alloc] initWithFrame:CGRectZero];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.distribution = UIStackViewDistributionFillEqually;
        row.spacing = 10.0;

        NSDictionary<NSString *, id> *first = visibleCategories[index];
        SpotifyCategoryTile *firstTile =
            [[SpotifyCategoryTile alloc]
                initWithTitle:first[@"title"]
                   background:
                [SpotifyTheme colorWithHex:
                    [first[@"color"] unsignedIntValue]
                                    alpha:1.0]
                 paletteIndex:[first[@"palette"] integerValue]];
        firstTile.tag = index;
        [firstTile addTarget:self
                      action:@selector(categoryTapped:)
            forControlEvents:UIControlEventTouchUpInside];
        [row addArrangedSubview:firstTile];

        if (index + 1 < visibleCategories.count) {
            NSDictionary<NSString *, id> *second =
                visibleCategories[index + 1];
            SpotifyCategoryTile *secondTile =
                [[SpotifyCategoryTile alloc]
                    initWithTitle:second[@"title"]
                       background:
                    [SpotifyTheme colorWithHex:
                        [second[@"color"] unsignedIntValue]
                                        alpha:1.0]
                     paletteIndex:[second[@"palette"] integerValue]];
            secondTile.tag = index + 1;
            [secondTile addTarget:self
                           action:@selector(categoryTapped:)
                 forControlEvents:UIControlEventTouchUpInside];
            [row addArrangedSubview:secondTile];
        } else {
            UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
            [row addArrangedSubview:spacer];
        }

        [self.categoryStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(104.0);
        }];
    }
}

- (void)rebuildHistoryChips {
    for (UIView *view in self.historyStack.arrangedSubviews.copy) {
        [self.historyStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    for (NSString *query in self.historyStore.queries) {
        SpotifyFilterPill *pill =
            [[SpotifyFilterPill alloc] initWithTitle:query];
        [pill addTarget:self
                 action:@selector(recentQueryTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [self.historyStack addArrangedSubview:pill];
    }
    self.clearHistoryButton.hidden = self.historyStore.queries.count == 0;
}

- (void)updateHotSearches:(NSArray<SpotifySearchSuggestion *> *)hotSearches {
    self.hotSearches = [hotSearches copy] ?: @[];
    [self rebuildSuggestionRowsInStack:self.hotSearchStack
                          suggestions:self.hotSearches
                             showsRank:YES];
    [self rebuildContent];
}

- (void)updateSuggestions:(NSArray<SpotifySearchSuggestion *> *)suggestions {
    self.suggestions = [suggestions copy] ?: @[];
    [self rebuildSuggestionRowsInStack:self.suggestionStack
                          suggestions:self.suggestions
                             showsRank:NO];
    [self rebuildContent];
}

- (void)rebuildSuggestionRowsInStack:(UIStackView *)stack
                         suggestions:(NSArray<SpotifySearchSuggestion *> *)suggestions
                            showsRank:(BOOL)showsRank {
    for (UIView *view in stack.arrangedSubviews.copy) {
        [stack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    NSInteger maximumCount = showsRank ? 5 : 6;
    for (NSInteger index = 0;
         index < suggestions.count && index < maximumCount;
         index++) {
        SpotifySearchSuggestionRowView *row =
            [[SpotifySearchSuggestionRowView alloc]
                initWithSuggestion:suggestions[(NSUInteger)index]
                         showsRank:showsRank];
        [row addTarget:self
                action:@selector(suggestionTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(showsRank ? 46.0 : 43.0);
        }];
    }
}

- (NSString *)currentQuery {
    return [self.searchField.text
        stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)submitCurrentQuery {
    NSString *query = [self currentQuery];
    if (query.length == 0) {
        [self.searchField becomeFirstResponder];
        return;
    }
    [self.searchField resignFirstResponder];
    UISelectionFeedbackGenerator *feedback =
        [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
    if (self.searchSubmittedBlock) {
        self.searchSubmittedBlock(query);
    }
}

- (void)searchTextChanged:(UITextField *)sender {
    [self updateSuggestions:@[]];
    [self rebuildContent];
    if (self.searchQueryChangedBlock) {
        self.searchQueryChangedBlock([self currentQuery]);
    }
}

- (void)searchHistoryDidChange:(NSNotification *)notification {
    [self rebuildContent];
}

- (void)searchPromptTapped:(SpotifySearchPromptView *)sender {
    [self submitCurrentQuery];
}

- (void)recentQueryTapped:(SpotifyFilterPill *)sender {
    self.searchField.text = sender.title;
    [self rebuildContent];
    [self submitCurrentQuery];
}

- (void)suggestionTapped:(SpotifySearchSuggestionRowView *)sender {
    self.searchField.text = sender.suggestion.keyword;
    [self updateSuggestions:@[]];
    [self rebuildContent];
    [self submitCurrentQuery];
}

- (void)clearHistoryTapped:(id)sender {
    [self.historyStore clear];
}

- (void)categoryTapped:(SpotifyCategoryTile *)sender {
    NSString *keyword = nil;
    if (sender.tag >= 0 && sender.tag < (NSInteger)self.visibleCategories.count) {
        keyword = self.visibleCategories[(NSUInteger)sender.tag][@"title"];
    }
    if (keyword.length == 0) {
        keyword = sender.categoryTitle;
    }
    if (keyword.length > 0 && self.searchSubmittedBlock) {
        [self.searchField resignFirstResponder];
        UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
        [feedback selectionChanged];
        self.searchSubmittedBlock(keyword);
        return;
    }
    if (self.actionBlock && keyword.length > 0) {
        self.actionBlock([NSString stringWithFormat:@"正在搜索：%@", keyword]);
    }
}

- (void)focusSearchField {
    [self.searchField becomeFirstResponder];
}

- (void)resetSearchField {
    self.searchField.text = nil;
    [self updateSuggestions:@[]];
    [self rebuildContent];
    if (self.searchQueryChangedBlock) {
        self.searchQueryChangedBlock(@"");
    }
}

#if DEBUG
- (void)debugApplySearchQuery:(NSString *)query {
    self.searchField.text = query;
    [self rebuildContent];
    [self submitCurrentQuery];
}
#endif

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self submitCurrentQuery];
    return NO;
}

@end
