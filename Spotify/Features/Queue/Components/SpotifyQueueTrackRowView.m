//
//  SpotifyQueueTrackRowView.m
//  Spotify
//

#import "SpotifyQueueTrackRowView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyQueueTrackRowView ()

@property (nonatomic, strong, readwrite) SpotifyTrack *track;
@property (nonatomic, assign, readwrite) NSInteger queueIndex;
@property (nonatomic, strong) UILabel *indexLabel;
@property (nonatomic, strong) UIImageView *playingView;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *durationLabel;
@property (nonatomic, strong) UIView *separatorView;

@end

@implementation SpotifyQueueTrackRowView

- (instancetype)initWithTrack:(SpotifyTrack *)track index:(NSInteger)index {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _track = track;
        _queueIndex = index;
        [self buildView];
        [self setCurrent:NO playing:NO];
    }
    return self;
}

- (void)buildView {
    self.layer.cornerRadius = 7.0;

    _indexLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _indexLabel.text = [NSString stringWithFormat:@"%ld", (long)(self.queueIndex + 1)];
    _indexLabel.textColor = [SpotifyTheme tertiaryText];
    _indexLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    _indexLabel.textAlignment = NSTextAlignmentCenter;
    [self addSubview:_indexLabel];

    _playingView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"waveform" size:15.0 weight:UIImageSymbolWeightSemibold]];
    _playingView.tintColor = [SpotifyTheme brandGreen];
    _playingView.contentMode = UIViewContentModeCenter;
    _playingView.hidden = YES;
    [self addSubview:_playingView];

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 5.0;
    [_artworkView configureWithTrack:self.track];
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = self.track.title;
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.text = self.track.artist;
    _artistLabel.textColor = [SpotifyTheme secondaryText];
    _artistLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    _artistLabel.numberOfLines = 1;
    [self addSubview:_artistLabel];

    _durationLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _durationLabel.text = [NSString stringWithFormat:@"%ld:%02ld",
                           (long)(self.track.durationSeconds / 60),
                           (long)(self.track.durationSeconds % 60)];
    _durationLabel.textColor = [SpotifyTheme tertiaryText];
    _durationLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightMedium];
    _durationLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:_durationLabel];

    _separatorView = [[UIView alloc] initWithFrame:CGRectZero];
    _separatorView.backgroundColor = [SpotifyTheme separator];
    [self addSubview:_separatorView];

    [_indexLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(self);
        make.width.mas_equalTo(24.0);
    }];
    [_playingView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(_indexLabel);
    }];
    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_indexLabel.mas_right).offset(5.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(44.0);
    }];
    [_durationLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-5.0);
        make.centerY.equalTo(self);
        make.width.mas_equalTo(42.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(11.0);
        make.right.lessThanOrEqualTo(_durationLabel.mas_left).offset(-9.0);
        make.top.equalTo(self).offset(11.0);
        make.height.mas_equalTo(18.0);
    }];
    [_artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(_durationLabel.mas_left).offset(-9.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(16.0);
    }];
    [_separatorView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView);
        make.right.bottom.equalTo(self);
        make.height.mas_equalTo(0.5);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel =
        [NSString stringWithFormat:@"%@，%@，%ld 分 %ld 秒",
         self.track.title,
         self.track.artist,
         (long)(self.track.durationSeconds / 60),
         (long)(self.track.durationSeconds % 60)];
}

- (void)setCurrent:(BOOL)current playing:(BOOL)playing {
    self.indexLabel.hidden = current;
    self.playingView.hidden = !current;
    self.playingView.image = [SpotifyTheme symbolNamed:
        playing ? @"waveform" : @"pause.fill"
                                                size:15.0
                                              weight:UIImageSymbolWeightSemibold];
    UIColor *color = current ? [SpotifyTheme brandGreen] : [SpotifyTheme primaryText];
    self.titleLabel.textColor = color;
    if (current) {
        self.accessibilityTraits =
            UIAccessibilityTraitButton | UIAccessibilityTraitSelected;
        self.accessibilityValue = playing ? @"正在播放" : @"当前歌曲，已暂停";
    } else {
        self.accessibilityTraits = UIAccessibilityTraitButton;
        self.accessibilityValue = nil;
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor =
        highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
}

@end
