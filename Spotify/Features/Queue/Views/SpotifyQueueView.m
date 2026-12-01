//
//  SpotifyQueueView.m
//  Spotify
//

#import "SpotifyQueueView.h"
#import "SpotifyQueueTrackRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyQueueView ()

@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UIButton *shuffleButton;
@property (nonatomic, strong) UIStackView *rowsStack;

@end

@implementation SpotifyQueueView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildInterface];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeButton setImage:[SpotifyTheme symbolNamed:@"xmark"
                                               size:16.0
                                             weight:UIImageSymbolWeightSemibold]
                 forState:UIControlStateNormal];
    closeButton.tintColor = [SpotifyTheme primaryText];
    closeButton.backgroundColor = [SpotifyTheme subtleSurface];
    closeButton.layer.cornerRadius = 16.0;
    closeButton.accessibilityLabel = @"关闭播放队列";
    [closeButton addTarget:self
                    action:@selector(closeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:closeButton];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"播放队列";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:22.0 weight:UIFontWeightHeavy];
    [self addSubview:titleLabel];

    _countLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _countLabel.textColor = [SpotifyTheme secondaryText];
    _countLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    [self addSubview:_countLabel];

    _shuffleButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _shuffleButton.layer.cornerRadius = 18.0;
    _shuffleButton.accessibilityLabel = @"随机播放";
    [_shuffleButton addTarget:self
                       action:@selector(shuffleTapped:)
             forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_shuffleButton];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    [self addSubview:scrollView];

    _rowsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _rowsStack.axis = UILayoutConstraintAxisVertical;
    _rowsStack.spacing = 0.0;
    [scrollView addSubview:_rowsStack];

    [closeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(20.0);
        make.top.equalTo(self).offset(16.0);
        make.width.height.mas_equalTo(32.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(closeButton.mas_right).offset(12.0);
        make.top.equalTo(self).offset(12.0);
        make.height.mas_equalTo(29.0);
    }];
    [_countLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(titleLabel);
        make.top.equalTo(titleLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(16.0);
    }];
    [_shuffleButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-20.0);
        make.centerY.equalTo(titleLabel);
        make.width.height.mas_equalTo(36.0);
    }];
    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self).offset(64.0);
        make.left.right.bottom.equalTo(self);
    }];
    _rowsStack.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [_rowsStack.topAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.topAnchor],
        [_rowsStack.bottomAnchor constraintEqualToAnchor:
            scrollView.contentLayoutGuide.bottomAnchor],
        [_rowsStack.leadingAnchor constraintEqualToAnchor:
            scrollView.frameLayoutGuide.leadingAnchor constant:14.0],
        [_rowsStack.trailingAnchor constraintEqualToAnchor:
            scrollView.frameLayoutGuide.trailingAnchor constant:-14.0]
    ]];
}

- (void)reloadWithTracks:(NSArray<SpotifyTrack *> *)tracks
            currentIndex:(NSInteger)currentIndex
                isPlaying:(BOOL)isPlaying
           shuffleEnabled:(BOOL)shuffleEnabled {
    for (UIView *view in self.rowsStack.arrangedSubviews.copy) {
        [self.rowsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    self.countLabel.text = tracks.count > 0
        ? [NSString stringWithFormat:@"共 %lu 首", (unsigned long)tracks.count]
        : @"队列为空";
    self.shuffleButton.tintColor =
        shuffleEnabled ? [SpotifyTheme brandGreen] : [SpotifyTheme secondaryText];
    self.shuffleButton.backgroundColor =
        shuffleEnabled ? [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.13]
                       : [SpotifyTheme subtleSurface];
    self.shuffleButton.accessibilityValue = shuffleEnabled ? @"开" : @"关";
    [self.shuffleButton setImage:[SpotifyTheme symbolNamed:@"shuffle"
                                                      size:18.0
                                                    weight:UIImageSymbolWeightSemibold]
                        forState:UIControlStateNormal];

    if (tracks.count == 0) {
        UILabel *emptyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        emptyLabel.text = @"从首页、搜索或音乐库播放内容后，队列会显示在这里。";
        emptyLabel.textColor = [SpotifyTheme secondaryText];
        emptyLabel.font = [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightRegular];
        emptyLabel.textAlignment = NSTextAlignmentCenter;
        emptyLabel.numberOfLines = 0;
        [self.rowsStack addArrangedSubview:emptyLabel];
        [emptyLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(120.0);
        }];
        return;
    }

    for (NSInteger index = 0; index < tracks.count; index++) {
        SpotifyQueueTrackRowView *row =
            [[SpotifyQueueTrackRowView alloc] initWithTrack:tracks[index] index:index];
        row.tag = index;
        [row setCurrent:index == currentIndex playing:isPlaying];
        [row addTarget:self
                action:@selector(rowTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [self.rowsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(64.0);
        }];
    }
}

- (void)closeTapped:(id)sender {
    if (self.closeBlock) self.closeBlock();
}

- (void)shuffleTapped:(id)sender {
    if (self.shuffleBlock) self.shuffleBlock();
}

- (void)rowTapped:(SpotifyQueueTrackRowView *)sender {
    if (self.trackSelectedBlock) {
        self.trackSelectedBlock(sender.queueIndex);
    }
}

@end
