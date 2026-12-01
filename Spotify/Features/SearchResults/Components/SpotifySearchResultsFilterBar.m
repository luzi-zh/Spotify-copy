//
//  SpotifySearchResultsFilterBar.m
//  Spotify
//

#import "SpotifySearchResultsFilterBar.h"
#import "SpotifyFilterPill.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchResultsFilterBar ()

@property (nonatomic, assign, readwrite) NSInteger selectedIndex;
@property (nonatomic, copy) NSArray<SpotifyFilterPill *> *pills;

@end

@implementation SpotifySearchResultsFilterBar

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsHorizontalScrollIndicator = NO;
    scrollView.alwaysBounceHorizontal = YES;
    [self addSubview:scrollView];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.spacing = 8.0;
    [scrollView addSubview:stack];

    NSArray<NSString *> *titles =
        @[@"全部", @"歌曲", @"专辑", @"艺人", @"歌单", @"播客"];
    NSMutableArray<SpotifyFilterPill *> *pills = [NSMutableArray array];
    for (NSInteger index = 0; index < titles.count; index++) {
        SpotifyFilterPill *pill =
            [[SpotifyFilterPill alloc] initWithTitle:titles[index]];
        pill.tag = index;
        pill.selected = index == 0;
        [pill addTarget:self
                 action:@selector(pillTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [stack addArrangedSubview:pill];
        [pills addObject:pill];
    }
    self.pills = pills;
    self.selectedIndex = 0;

    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.bottomAnchor],
        [stack.heightAnchor constraintEqualToAnchor:
            scrollView.frameLayoutGuide.heightAnchor]
    ]];
}

- (void)selectFilterAtIndex:(NSInteger)index {
    NSInteger safeIndex = MAX(0, MIN(index, (NSInteger)self.pills.count - 1));
    self.selectedIndex = safeIndex;
    for (SpotifyFilterPill *pill in self.pills) {
        pill.selected = pill.tag == safeIndex;
    }
}

- (void)pillTapped:(SpotifyFilterPill *)sender {
    if (sender.tag == self.selectedIndex) {
        return;
    }
    [self selectFilterAtIndex:sender.tag];
    UISelectionFeedbackGenerator *feedback =
        [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
    if (self.filterSelectedBlock) {
        self.filterSelectedBlock(self.selectedIndex);
    }
}

@end
