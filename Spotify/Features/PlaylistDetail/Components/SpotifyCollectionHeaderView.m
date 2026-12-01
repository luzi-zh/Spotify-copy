//
//  SpotifyCollectionHeaderView.m
//  Spotify
//

#import "SpotifyCollectionHeaderView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyPlayButton.h"
#import "SpotifyPlaybackManager.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyCollectionHeaderView ()

@property (nonatomic, strong) SpotifyTrack *collection;
@property (nonatomic, strong) SpotifyPlayButton *playButton;
@property (nonatomic, strong) UILabel *trackCountLabel;
@property (nonatomic, strong) UILabel *songCountLabel;

@end

@implementation SpotifyCollectionHeaderView

- (instancetype)initWithCollection:(SpotifyTrack *)collection
                          trackCount:(NSInteger)trackCount {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.collection = collection;
        self.axis = UILayoutConstraintAxisVertical;
        self.alignment = UIStackViewAlignmentFill;
        self.spacing = 18.0;

        UIView *navigationRow = [self makeNavigationRow];
        UIView *collectionHeader = [self makeCollectionHeader:collection trackCount:trackCount];
        UIView *actionsRow = [self makeActionsRow];
        UIView *songsHeader = [self makeSongsHeader:trackCount];
        [self addArrangedSubview:navigationRow];
        [self addArrangedSubview:collectionHeader];
        [self addArrangedSubview:actionsRow];
        [self addArrangedSubview:songsHeader];
        [self setCustomSpacing:12.0 afterView:navigationRow];
        [self setCustomSpacing:18.0 afterView:collectionHeader];
        [self setCustomSpacing:26.0 afterView:actionsRow];
        [self setCustomSpacing:8.0 afterView:songsHeader];

        [navigationRow mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(44.0);
        }];
        [collectionHeader mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(148.0);
        }];
        [actionsRow mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(52.0);
        }];
        [songsHeader mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(28.0);
        }];
    }
    return self;
}

- (UIButton *)makeIconButtonWithSymbol:(NSString *)symbol action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[SpotifyTheme symbolNamed:symbol
                                          size:18.0
                                        weight:UIImageSymbolWeightSemibold]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme primaryText];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (UIView *)makeNavigationRow {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    UIButton *backButton = [self makeIconButtonWithSymbol:@"chevron.left"
                                                   action:@selector(backTapped:)];
    backButton.accessibilityLabel = @"返回";
    [container addSubview:backButton];

    UILabel *navTitle = [[UILabel alloc] initWithFrame:CGRectZero];
    navTitle.text = [self navigationTitle];
    navTitle.textColor = [SpotifyTheme secondaryText];
    navTitle.font = [SpotifyTheme fontOfSize:10.0 weight:UIFontWeightBold];
    navTitle.textAlignment = NSTextAlignmentCenter;
    [container addSubview:navTitle];

    UIButton *moreButton = [self makeIconButtonWithSymbol:@"ellipsis"
                                                   action:@selector(moreTapped:)];
    moreButton.accessibilityLabel = @"更多选项";
    [container addSubview:moreButton];

    [backButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.width.height.mas_equalTo(38.0);
    }];
    [navTitle mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(container);
    }];
    [moreButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
        make.width.height.mas_equalTo(38.0);
    }];
    return container;
}

- (UIView *)makeCollectionHeader:(SpotifyTrack *)collection trackCount:(NSInteger)trackCount {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    SpotifyArtworkView *artwork = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    artwork.layer.cornerRadius = 8.0;
    [artwork configureWithTrack:collection];
    artwork.showsCaption = YES;
    [container addSubview:artwork];

    UILabel *typeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    typeLabel.text = [self collectionTypeTitle];
    typeLabel.textColor = [SpotifyTheme primaryText];
    typeLabel.font = [SpotifyTheme fontOfSize:10.0 weight:UIFontWeightBold];
    [container addSubview:typeLabel];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = collection.title;
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:26.0 weight:UIFontWeightHeavy];
    titleLabel.numberOfLines = 2;
    [container addSubview:titleLabel];

    UILabel *descriptionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    descriptionLabel.text = collection.artist;
    descriptionLabel.textColor = [SpotifyTheme secondaryText];
    descriptionLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    descriptionLabel.numberOfLines = 2;
    [container addSubview:descriptionLabel];

    self.trackCountLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.trackCountLabel.textColor = [SpotifyTheme secondaryText];
    self.trackCountLabel.font =
        [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightMedium];
    [container addSubview:self.trackCountLabel];

    [artwork mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.bottom.equalTo(container);
        make.width.equalTo(artwork.mas_height);
    }];
    [typeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(artwork.mas_right).offset(16.0);
        make.top.equalTo(container).offset(12.0);
        make.right.equalTo(container);
        make.height.mas_equalTo(15.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(typeLabel);
        make.right.equalTo(container);
        make.top.equalTo(typeLabel.mas_bottom).offset(6.0);
        make.height.mas_greaterThanOrEqualTo(32.0);
    }];
    [descriptionLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(typeLabel);
        make.right.equalTo(container);
        make.top.equalTo(titleLabel.mas_bottom).offset(5.0);
    }];
    [self.trackCountLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(typeLabel);
        make.right.equalTo(container);
        make.top.equalTo(descriptionLabel.mas_bottom).offset(7.0);
        make.height.mas_equalTo(16.0);
    }];
    [self updateTrackCount:trackCount];
    return container;
}

- (UIView *)makeActionsRow {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    _playButton = [[SpotifyPlayButton alloc] initWithDiameter:50.0];
    [_playButton addTarget:self
                    action:@selector(playTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:_playButton];

    UILabel *playLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    playLabel.text = @"播放全部";
    playLabel.textColor = [SpotifyTheme primaryText];
    playLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightSemibold];
    [container addSubview:playLabel];

    UIButton *shuffleButton = [self makeIconButtonWithSymbol:@"shuffle"
                                                     action:@selector(shuffleTapped:)];
    shuffleButton.tintColor = [SpotifyTheme secondaryText];
    shuffleButton.accessibilityLabel = @"随机播放";
    [container addSubview:shuffleButton];

    [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
        make.width.height.mas_equalTo(50.0);
    }];
    [playLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_playButton.mas_right).offset(10.0);
        make.centerY.equalTo(container);
    }];
    [shuffleButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
        make.width.height.mas_equalTo(38.0);
    }];
    return container;
}

- (UIView *)makeSongsHeader:(NSInteger)trackCount {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = self.collection.remoteType == SpotifyTrackRemoteTypeRadio
        ? @"节目"
        : @"歌曲";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:20.0 weight:UIFontWeightBold];
    [container addSubview:titleLabel];

    self.songCountLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.songCountLabel.textColor = [SpotifyTheme secondaryText];
    self.songCountLabel.font =
        [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightMedium];
    self.songCountLabel.textAlignment = NSTextAlignmentRight;
    [container addSubview:self.songCountLabel];

    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(container);
    }];
    [self.songCountLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(container);
    }];
    [self updateTrackCount:trackCount];
    return container;
}

- (void)updateTrackCount:(NSInteger)trackCount {
    NSInteger safeCount = MAX(0, trackCount);
    if (self.collection.remoteType == SpotifyTrackRemoteTypeRadio) {
        self.trackCountLabel.text =
            [NSString stringWithFormat:@"%ld 期节目", (long)safeCount];
        self.songCountLabel.text =
            [NSString stringWithFormat:@"共 %ld 期", (long)safeCount];
    } else {
        self.trackCountLabel.text =
            [NSString stringWithFormat:@"%ld 首歌曲", (long)safeCount];
        self.songCountLabel.text =
            [NSString stringWithFormat:@"共 %ld 首", (long)safeCount];
    }
}

- (NSString *)navigationTitle {
    switch (self.collection.remoteType) {
        case SpotifyTrackRemoteTypeAlbum:
            return @"专辑";
        case SpotifyTrackRemoteTypeArtist:
            return @"艺人";
        case SpotifyTrackRemoteTypeRadio:
            return @"播客";
        default:
            return @"歌单";
    }
}

- (NSString *)collectionTypeTitle {
    if (self.collection.isDemo) {
        return [NSString stringWithFormat:@"精选合集 · %@", SpotifyCopyDemoBadge];
    }
    if ([self.collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDLikedMusic]) {
        return [NSString stringWithFormat:@"喜欢的音乐 · %@",
                [SpotifyPlaybackManager sharedManager].likedTracksSourceDescription];
    }
    if ([self.collection.localIdentifier isEqualToString:SpotifyLocalCollectionIDRecentPlays]) {
        return @"本机收听记录";
    }
    switch (self.collection.remoteType) {
        case SpotifyTrackRemoteTypeAlbum:
            return @"网易云专辑";
        case SpotifyTrackRemoteTypeArtist:
            return @"热门作品";
        case SpotifyTrackRemoteTypeRadio:
            return @"网易云播客";
        case SpotifyTrackRemoteTypePlaylist:
            return @"网易云歌单";
        default:
            return @"自建歌单";
    }
}

- (void)setPlaying:(BOOL)playing {
    [self.playButton setPlaying:playing animated:YES];
}

- (void)backTapped:(id)sender {
    if (self.backBlock) self.backBlock();
}

- (void)moreTapped:(id)sender {
    if (self.moreBlock) self.moreBlock();
}

- (void)playTapped:(id)sender {
    if (self.playBlock) self.playBlock();
}

- (void)shuffleTapped:(id)sender {
    if (self.shuffleBlock) self.shuffleBlock();
}

@end
