//
//  SpotifyShelfView.m
//  Spotify
//

#import "SpotifyShelfView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyEmptyStateView.h"
#import "SpotifyMusicCardView.h"
#import "SpotifySectionHeaderView.h"
#import <Masonry/Masonry.h>

@interface SpotifyShelfView ()

@property (nonatomic, strong) UIScrollView *cardsScrollView;
@property (nonatomic, strong) UIStackView *cardsStack;
@property (nonatomic, strong) SpotifyEmptyStateView *emptyStateView;

@end

@implementation SpotifyShelfView

- (instancetype)initWithTitle:(NSString *)title tracks:(NSArray<SpotifyTrack *> *)tracks {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildViewWithTitle:title tracks:tracks];
    }
    return self;
}

- (void)buildViewWithTitle:(NSString *)title tracks:(NSArray<SpotifyTrack *> *)tracks {
    SpotifySectionHeaderView *header =
        [[SpotifySectionHeaderView alloc] initWithTitle:title showsSeeAll:YES];
    __weak typeof(self) weakSelf = self;
    header.seeAllBlock = ^{
        if (weakSelf.seeAllBlock) {
            weakSelf.seeAllBlock();
        }
    };
    [self addSubview:header];

    _cardsScrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    _cardsScrollView.showsHorizontalScrollIndicator = NO;
    _cardsScrollView.alwaysBounceHorizontal = YES;
    _cardsScrollView.decelerationRate = UIScrollViewDecelerationRateFast;
    _cardsScrollView.contentInset = UIEdgeInsetsMake(0.0, 0.0, 0.0, 20.0);
    [self addSubview:_cardsScrollView];

    _cardsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _cardsStack.axis = UILayoutConstraintAxisHorizontal;
    _cardsStack.alignment = UIStackViewAlignmentFill;
    _cardsStack.spacing = 12.0;
    _cardsStack.translatesAutoresizingMaskIntoConstraints = NO;
    [_cardsScrollView addSubview:_cardsStack];

    _emptyStateView =
        [[SpotifyEmptyStateView alloc] initWithSymbolName:@"music.note.list"
                                                    title:SpotifyCopyNoContentTitle
                                                  message:SpotifyCopyNoContentMessage
                                              actionTitle:nil];
    _emptyStateView.hidden = YES;
    [self addSubview:_emptyStateView];

    [self rebuildCardsWithTracks:tracks];

    [header mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.right.equalTo(self);
    }];
    [_cardsScrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(self);
        make.top.equalTo(header.mas_bottom).offset(10.0);
    }];
    [_emptyStateView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(self);
        make.top.equalTo(header.mas_bottom).offset(10.0);
    }];

    UILayoutGuide *contentGuide = _cardsScrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = _cardsScrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_cardsStack.leadingAnchor constraintEqualToAnchor:contentGuide.leadingAnchor],
        [_cardsStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor],
        [_cardsStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor],
        [_cardsStack.trailingAnchor constraintEqualToAnchor:contentGuide.trailingAnchor],
        [_cardsStack.heightAnchor constraintEqualToAnchor:frameGuide.heightAnchor]
    ]];
}

- (void)configureEmptyStateWithSymbolName:(nullable NSString *)symbolName
                                    title:(NSString *)title
                                  message:(nullable NSString *)message {
    [self.emptyStateView configureWithSymbolName:symbolName
                                           title:title
                                         message:message
                                     actionTitle:nil];
}

- (void)updateTracks:(NSArray<SpotifyTrack *> *)tracks {
    [UIView animateWithDuration:0.12 animations:^{
        self.cardsStack.alpha = 0.0;
    } completion:^(BOOL finished) {
        [self rebuildCardsWithTracks:tracks];
        [UIView animateWithDuration:0.2 animations:^{
            self.cardsStack.alpha = 1.0;
        }];
    }];
}

- (void)rebuildCardsWithTracks:(NSArray<SpotifyTrack *> *)tracks {
    for (UIView *view in self.cardsStack.arrangedSubviews.copy) {
        [self.cardsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    BOOL isEmpty = tracks.count == 0;
    self.cardsScrollView.hidden = isEmpty;
    self.emptyStateView.hidden = !isEmpty;
    if (isEmpty) {
        return;
    }

    for (SpotifyTrack *track in tracks) {
        SpotifyMusicCardView *card =
            [[SpotifyMusicCardView alloc] initWithTrack:track];
        [card addTarget:self
                 action:@selector(cardTapped:)
       forControlEvents:UIControlEventTouchUpInside];
        [self.cardsStack addArrangedSubview:card];
        [card mas_makeConstraints:^(MASConstraintMaker *make) {
            make.width.mas_equalTo(150.0);
        }];
    }
}

- (void)cardTapped:(SpotifyMusicCardView *)sender {
    if (self.trackSelectedBlock) {
        self.trackSelectedBlock(sender.track);
    }
}

#if DEBUG
- (void)debugScrollToEnd {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self.cardsScrollView layoutIfNeeded];
        CGFloat maximumOffset =
            MAX(0.0, self.cardsScrollView.contentSize.width -
                     CGRectGetWidth(self.cardsScrollView.bounds));
        [self.cardsScrollView setContentOffset:CGPointMake(maximumOffset, 0.0) animated:NO];
    });
}
#endif

@end
