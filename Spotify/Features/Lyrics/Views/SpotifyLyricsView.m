//
//  SpotifyLyricsView.m
//  Spotify
//

#import "SpotifyLyricsView.h"
#import "SpotifyLyricLine.h"
#import "SpotifyLyricsHeaderView.h"
#import "SpotifyLyricsPlaybackBarView.h"
#import "SpotifyLyricsTrackHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyLyricsLineCell : UITableViewCell

@property (nonatomic, strong) UILabel *lyricLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UIStackView *stackView;
@property (nonatomic, strong, nullable) SpotifyLyricLine *line;
@property (nonatomic, assign) BOOL timedLyrics;

- (void)configureWithLine:(SpotifyLyricLine *)line
                     active:(BOOL)active
                timedLyrics:(BOOL)timedLyrics
                 animated:(BOOL)animated;

@end

@implementation SpotifyLyricsLineCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style
               reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.contentView.backgroundColor = UIColor.clearColor;
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        _lyricLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _lyricLabel.numberOfLines = 0;
        _lyricLabel.isAccessibilityElement = NO;

        _translationLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _translationLabel.numberOfLines = 0;
        _translationLabel.isAccessibilityElement = NO;

        self.isAccessibilityElement = YES;

        _stackView = [[UIStackView alloc] initWithArrangedSubviews:@[
            _lyricLabel, _translationLabel
        ]];
        _stackView.axis = UILayoutConstraintAxisVertical;
        _stackView.alignment = UIStackViewAlignmentFill;
        _stackView.spacing = 5.0;
        [self.contentView addSubview:_stackView];

        [_stackView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self.contentView).offset(24.0);
            make.right.equalTo(self.contentView).offset(-24.0);
            make.top.equalTo(self.contentView).offset(8.0);
            make.bottom.equalTo(self.contentView).offset(-8.0);
        }];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.line = nil;
    self.lyricLabel.text = nil;
    self.translationLabel.text = nil;
    self.translationLabel.hidden = YES;
}

- (void)configureWithLine:(SpotifyLyricLine *)line
                     active:(BOOL)active
                timedLyrics:(BOOL)timedLyrics
                 animated:(BOOL)animated {
    self.line = line;
    self.timedLyrics = timedLyrics;
    self.lyricLabel.text = line.text;
    self.translationLabel.text = line.translation;
    self.translationLabel.hidden = line.translation.length == 0;

    void (^appearance)(void) = ^{
        if (timedLyrics) {
            self.lyricLabel.font = [SpotifyTheme fontOfSize:active ? 27.0 : 24.0
                                                       weight:active
                                                           ? UIFontWeightHeavy
                                                           : UIFontWeightBold];
            self.lyricLabel.textColor = [UIColor colorWithWhite:1.0
                                                          alpha:active ? 1.0 : 0.34];
            self.translationLabel.font =
                [SpotifyTheme fontOfSize:active ? 14.5 : 13.5
                                    weight:active ? UIFontWeightSemibold
                                                  : UIFontWeightRegular];
            self.translationLabel.textColor =
                [UIColor colorWithWhite:1.0 alpha:active ? 0.72 : 0.24];
        } else {
            self.lyricLabel.font =
                [SpotifyTheme fontOfSize:19.0 weight:UIFontWeightSemibold];
            self.lyricLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.82];
            self.translationLabel.font =
                [SpotifyTheme fontOfSize:13.5 weight:UIFontWeightMedium];
            self.translationLabel.textColor =
                [UIColor colorWithWhite:1.0 alpha:0.52];
        }
    };
    if (animated) {
        [UIView transitionWithView:self.stackView
                          duration:0.18
                           options:UIViewAnimationOptionTransitionCrossDissolve |
                                   UIViewAnimationOptionAllowUserInteraction
                        animations:appearance
                        completion:nil];
    } else {
        appearance();
    }
    self.accessibilityLabel = line.translation.length > 0
        ? [NSString stringWithFormat:@"%@，%@", line.text, line.translation]
        : line.text;
    UIAccessibilityTraits traits =
        timedLyrics ? UIAccessibilityTraitButton : UIAccessibilityTraitStaticText;
    self.accessibilityTraits =
        active ? traits | UIAccessibilityTraitSelected : traits;
    if (timedLyrics) {
        self.accessibilityHint = @"轻点跳转到这一句";
    } else {
        self.accessibilityHint = nil;
    }
}

@end

@interface SpotifyLyricsView () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) CAGradientLayer *backgroundGradient;
@property (nonatomic, strong) UIView *lyricsMaskContainer;
@property (nonatomic, strong) CAGradientLayer *lyricsFadeMask;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) SpotifyLyricsHeaderView *headerView;
@property (nonatomic, strong) SpotifyLyricsTrackHeaderView *trackHeaderView;
@property (nonatomic, strong) SpotifyLyricsPlaybackBarView *playbackBar;
@property (nonatomic, strong) UIView *loadingContainer;
@property (nonatomic, strong) UIActivityIndicatorView *activityIndicator;
@property (nonatomic, strong) UILabel *loadingLabel;
@property (nonatomic, strong) UIView *emptyContainer;
@property (nonatomic, strong) UIImageView *emptyImageView;
@property (nonatomic, strong) UILabel *emptyTitleLabel;
@property (nonatomic, strong) UILabel *emptyMessageLabel;
@property (nonatomic, strong) UIButton *retryButton;
@property (nonatomic, strong, nullable) SpotifyLyrics *lyrics;
@property (nonatomic, strong, nullable) SpotifyTrack *track;
@property (nonatomic, copy, nullable) NSString *displayedTrackKey;
@property (nonatomic, assign) NSInteger activeLineIndex;

@end

@implementation SpotifyLyricsView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _activeLineIndex = NSNotFound;
        self.backgroundColor = [SpotifyTheme background];
        [self buildBackground];
        [self buildInterface];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.backgroundGradient.frame = self.bounds;
    self.lyricsFadeMask.frame = self.lyricsMaskContainer.bounds;
    [CATransaction commit];
}

- (void)buildBackground {
    self.backgroundGradient = [CAGradientLayer layer];
    self.backgroundGradient.startPoint = CGPointMake(0.1, 0.0);
    self.backgroundGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.layer addSublayer:self.backgroundGradient];
}

- (void)buildInterface {
    self.headerView = [[SpotifyLyricsHeaderView alloc] initWithFrame:CGRectZero];
    [self addSubview:self.headerView];
    __weak typeof(self) weakSelf = self;
    self.headerView.closeBlock = ^{
        if (weakSelf.closeBlock) {
            weakSelf.closeBlock();
        }
    };

    self.trackHeaderView =
        [[SpotifyLyricsTrackHeaderView alloc] initWithFrame:CGRectZero];
    [self addSubview:self.trackHeaderView];

    self.lyricsMaskContainer = [[UIView alloc] initWithFrame:CGRectZero];
    self.lyricsMaskContainer.backgroundColor = UIColor.clearColor;
    [self addSubview:self.lyricsMaskContainer];

    self.lyricsFadeMask = [CAGradientLayer layer];
    self.lyricsFadeMask.colors = @[
        (id)UIColor.clearColor.CGColor,
        (id)UIColor.whiteColor.CGColor,
        (id)UIColor.whiteColor.CGColor,
        (id)UIColor.clearColor.CGColor
    ];
    self.lyricsFadeMask.locations = @[@0.0, @0.08, @0.90, @1.0];
    self.lyricsFadeMask.startPoint = CGPointMake(0.5, 0.0);
    self.lyricsFadeMask.endPoint = CGPointMake(0.5, 1.0);
    self.lyricsMaskContainer.layer.mask = self.lyricsFadeMask;

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero
                                                  style:UITableViewStylePlain];
    self.tableView.backgroundColor = UIColor.clearColor;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.showsVerticalScrollIndicator = NO;
    self.tableView.alwaysBounceVertical = YES;
    self.tableView.contentInset = UIEdgeInsetsMake(38.0, 0.0, 48.0, 0.0);
    self.tableView.estimatedRowHeight = 62.0;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.tableView registerClass:[SpotifyLyricsLineCell class]
           forCellReuseIdentifier:@"SpotifyLyricsLineCell"];
    [self.lyricsMaskContainer addSubview:self.tableView];

    self.loadingContainer = [[UIView alloc] initWithFrame:CGRectZero];
    [self addSubview:self.loadingContainer];
    UIStackView *loadingStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    loadingStack.axis = UILayoutConstraintAxisVertical;
    loadingStack.alignment = UIStackViewAlignmentCenter;
    loadingStack.spacing = 14.0;
    [self.loadingContainer addSubview:loadingStack];

    self.activityIndicator =
        [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:
            UIActivityIndicatorViewStyleMedium];
    self.activityIndicator.color = [SpotifyTheme primaryText];
    [loadingStack addArrangedSubview:self.activityIndicator];

    self.loadingLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.loadingLabel.textColor = [SpotifyTheme secondaryText];
    self.loadingLabel.font =
        [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightMedium];
    self.loadingLabel.textAlignment = NSTextAlignmentCenter;
    [loadingStack addArrangedSubview:self.loadingLabel];

    [loadingStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self.loadingContainer);
        make.left.greaterThanOrEqualTo(self.loadingContainer).offset(28.0);
        make.right.lessThanOrEqualTo(self.loadingContainer).offset(-28.0);
    }];

    [self buildEmptyState];

    self.playbackBar =
        [[SpotifyLyricsPlaybackBarView alloc] initWithFrame:CGRectZero];
    [self addSubview:self.playbackBar];
    self.playbackBar.previousBlock = ^{
        if (weakSelf.previousBlock) {
            weakSelf.previousBlock();
        }
    };
    self.playbackBar.playBlock = ^{
        if (weakSelf.playBlock) {
            weakSelf.playBlock();
        }
    };
    self.playbackBar.nextBlock = ^{
        if (weakSelf.nextBlock) {
            weakSelf.nextBlock();
        }
    };

    [self.headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.mas_safeAreaLayoutGuideTop).offset(2.0);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.height.mas_equalTo(38.0);
    }];
    [self.trackHeaderView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.headerView.mas_bottom).offset(8.0);
        make.left.equalTo(self).offset(24.0);
        make.right.equalTo(self).offset(-24.0);
        make.height.mas_equalTo(58.0);
    }];
    [self.playbackBar mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(16.0);
        make.right.equalTo(self).offset(-16.0);
        make.bottom.equalTo(self.mas_safeAreaLayoutGuideBottom).offset(-8.0);
        make.height.mas_equalTo(66.0);
    }];
    [self.lyricsMaskContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.trackHeaderView.mas_bottom).offset(2.0);
        make.left.right.equalTo(self);
        make.bottom.equalTo(self.playbackBar.mas_top).offset(-4.0);
    }];
    [self.tableView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.lyricsMaskContainer);
    }];
    [self.loadingContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.lyricsMaskContainer);
    }];
    [self.emptyContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self.lyricsMaskContainer);
    }];
}

- (void)buildEmptyState {
    self.emptyContainer = [[UIView alloc] initWithFrame:CGRectZero];
    self.emptyContainer.hidden = YES;
    [self addSubview:self.emptyContainer];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 10.0;
    [self.emptyContainer addSubview:stack];

    self.emptyImageView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"text.quote"
                            size:31.0
                          weight:UIImageSymbolWeightRegular]];
    self.emptyImageView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.38];
    self.emptyImageView.contentMode = UIViewContentModeCenter;
    [stack addArrangedSubview:self.emptyImageView];

    self.emptyTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.emptyTitleLabel.textColor = [SpotifyTheme primaryText];
    self.emptyTitleLabel.font =
        [SpotifyTheme fontOfSize:20.0 weight:UIFontWeightHeavy];
    self.emptyTitleLabel.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:self.emptyTitleLabel];

    self.emptyMessageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.emptyMessageLabel.textColor = [SpotifyTheme secondaryText];
    self.emptyMessageLabel.font =
        [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    self.emptyMessageLabel.textAlignment = NSTextAlignmentCenter;
    self.emptyMessageLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.emptyMessageLabel];

    self.retryButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.retryButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.retryButton.layer.cornerRadius = 17.0;
    [self.retryButton setTitle:@"重新加载"
                       forState:UIControlStateNormal];
    [self.retryButton setTitleColor:[SpotifyTheme primaryText]
                           forState:UIControlStateNormal];
    self.retryButton.titleLabel.font =
        [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    [self.retryButton addTarget:self
                         action:@selector(retryTapped:)
               forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.retryButton];

    [self.retryButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.mas_greaterThanOrEqualTo(86.0);
        make.height.mas_equalTo(34.0);
    }];
    [self.emptyMessageLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.mas_lessThanOrEqualTo(280.0);
    }];
    [stack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self.emptyContainer);
        make.left.greaterThanOrEqualTo(self.emptyContainer).offset(24.0);
        make.right.lessThanOrEqualTo(self.emptyContainer).offset(-24.0);
    }];
}

- (void)updateTrack:(SpotifyTrack *)track animated:(BOOL)animated {
    NSString *trackKey = [self keyForTrack:track];
    if ([trackKey isEqualToString:self.displayedTrackKey ?: @""]) {
        return;
    }
    self.track = track;
    self.displayedTrackKey = trackKey;
    [self.trackHeaderView updateTrack:track];
    [self.playbackBar updateTrack:track];

    NSArray<UIColor *> *oldColors = self.backgroundGradient.colors;
    NSArray<UIColor *> *palette =
        [SpotifyTheme dimmmedPaletteForIndex:track.paletteIndex];
    NSArray *newColors = @[
        (id)palette[0].CGColor,
        (id)palette[1].CGColor,
        (id)palette[2].CGColor
    ];
    self.backgroundGradient.colors = newColors;
    if (animated && oldColors.count > 0) {
        CABasicAnimation *animation =
            [CABasicAnimation animationWithKeyPath:@"colors"];
        animation.fromValue = oldColors;
        animation.toValue = newColors;
        animation.duration = 0.35;
        [self.backgroundGradient addAnimation:animation forKey:@"palette"];
    }
    if (animated) {
        [UIView animateWithDuration:0.14 animations:^{
            self.trackHeaderView.alpha = 0.25;
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.2 animations:^{
                self.trackHeaderView.alpha = 1.0;
            }];
        }];
    }
}

- (void)showLoadingWithMessage:(NSString *)message {
    self.lyrics = nil;
    self.activeLineIndex = NSNotFound;
    self.tableView.hidden = YES;
    self.emptyContainer.hidden = YES;
    self.loadingContainer.hidden = NO;
    self.loadingLabel.text = message;
    [self.activityIndicator startAnimating];
    [self.trackHeaderView updateStatusText:@"加载中"];
}

- (void)showLyrics:(SpotifyLyrics *)lyrics forTrack:(SpotifyTrack *)track {
    [self updateTrack:track animated:NO];
    self.lyrics = lyrics;
    self.activeLineIndex = NSNotFound;
    self.loadingContainer.hidden = YES;
    self.emptyContainer.hidden = YES;
    self.tableView.hidden = NO;
    [self.activityIndicator stopAnimating];
    BOOL hasTranslation = NO;
    for (SpotifyLyricLine *line in lyrics.lines) {
        if (line.translation.length > 0) {
            hasTranslation = YES;
            break;
        }
    }
    NSString *statusText = @"纯文本歌词";
    if (lyrics.hasTimedLyrics) {
        statusText = hasTranslation ? @"逐行同步 · 翻译" : @"逐行同步";
    }
    [self.trackHeaderView updateStatusText:statusText];
    [self.tableView reloadData];
    [self.tableView setContentOffset:CGPointMake(0.0, -38.0) animated:NO];
}

- (void)showEmptyStateWithTitle:(NSString *)title
                        message:(NSString *)message
                    allowsRetry:(BOOL)allowsRetry {
    self.lyrics = nil;
    self.activeLineIndex = NSNotFound;
    self.loadingContainer.hidden = YES;
    self.tableView.hidden = YES;
    self.emptyContainer.hidden = NO;
    self.emptyTitleLabel.text = title;
    self.emptyMessageLabel.text = message;
    self.retryButton.hidden = !allowsRetry;
    [self.activityIndicator stopAnimating];
    [self.trackHeaderView updateStatusText:@"暂无歌词"];
}

- (void)updateActiveLine:(NSInteger)lineIndex animated:(BOOL)animated {
    if (self.lyrics == nil || self.lyrics.hasTimedLyrics == NO ||
        lineIndex == self.activeLineIndex) {
        return;
    }
    NSInteger previousIndex = self.activeLineIndex;
    self.activeLineIndex = lineIndex;

    [self updateCellAtIndex:previousIndex animated:YES];
    [self updateCellAtIndex:lineIndex animated:YES];
    [self.tableView beginUpdates];
    [self.tableView endUpdates];
    if (lineIndex != NSNotFound && lineIndex < (NSInteger)self.lyrics.lines.count) {
        if (!self.tableView.isDragging && !self.tableView.isDecelerating) {
            [self.tableView
                scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:lineIndex
                                                         inSection:0]
                       atScrollPosition:UITableViewScrollPositionMiddle
                               animated:animated];
        }
    }
}

- (void)updatePlaying:(BOOL)playing {
    [self.playbackBar updatePlaying:playing];
}

- (void)updateProgress:(CGFloat)progress {
    [self.playbackBar updateProgress:progress];
}

- (void)updateCellAtIndex:(NSInteger)index animated:(BOOL)animated {
    if (index == NSNotFound || self.lyrics == nil ||
        index < 0 || index >= (NSInteger)self.lyrics.lines.count) {
        return;
    }
    NSIndexPath *indexPath = [NSIndexPath indexPathForRow:index inSection:0];
    SpotifyLyricsLineCell *cell =
        (SpotifyLyricsLineCell *)[self.tableView cellForRowAtIndexPath:indexPath];
    if (cell == nil) {
        return;
    }
    [cell configureWithLine:self.lyrics.lines[index]
                     active:index == self.activeLineIndex
                timedLyrics:self.lyrics.hasTimedLyrics
                     animated:animated];
}

- (NSString *)keyForTrack:(SpotifyTrack *)track {
    if (track.remoteType != SpotifyTrackRemoteTypeNone && track.remoteID != 0) {
        return [NSString stringWithFormat:@"%ld|%lld",
            (long)track.remoteType, track.remoteID];
    }
    return [NSString stringWithFormat:@"%@|%@|%ld",
        track.title, track.artist, (long)track.durationSeconds];
}

- (NSInteger)tableView:(UITableView *)tableView
 numberOfRowsInSection:(NSInteger)section {
    return self.lyrics.lines.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
         cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    SpotifyLyricsLineCell *cell = [tableView
        dequeueReusableCellWithIdentifier:@"SpotifyLyricsLineCell"
                             forIndexPath:indexPath];
    BOOL active = indexPath.row == self.activeLineIndex;
    [cell configureWithLine:self.lyrics.lines[indexPath.row]
                     active:active
                timedLyrics:self.lyrics.hasTimedLyrics
                     animated:NO];
    return cell;
}

- (void)tableView:(UITableView *)tableView
didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:NO];
    if (self.lyrics.hasTimedLyrics == NO ||
        indexPath.row >= (NSInteger)self.lyrics.lines.count) {
        return;
    }
    SpotifyLyricLine *line = self.lyrics.lines[indexPath.row];
    if (self.lineSelectedBlock) {
        self.lineSelectedBlock(line.timestamp);
    }
}

- (void)retryTapped:(id)sender {
    if (self.retryBlock) {
        self.retryBlock();
    }
}

@end
