//
//  SpotifyLyricsPlaybackBarView.m
//  Spotify
//

#import "SpotifyLyricsPlaybackBarView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyPlayButton.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyLyricsPlaybackBarView ()

@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) SpotifyPlayButton *playButton;
@property (nonatomic, strong) UIView *progressTrack;
@property (nonatomic, strong) UIView *progressFill;
@property (nonatomic, assign) CGFloat progress;

@end

@implementation SpotifyLyricsPlaybackBarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.backgroundColor = [SpotifyTheme colorWithHex:0x1D1D1D alpha:0.98];
    self.layer.cornerRadius = 13.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
    self.layer.borderWidth = 1.0;
    self.clipsToBounds = YES;

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 7.0;
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.textColor = [SpotifyTheme secondaryText];
    _artistLabel.font = [SpotifyTheme fontOfSize:10.0 weight:UIFontWeightRegular];
    _artistLabel.numberOfLines = 1;
    [self addSubview:_artistLabel];

    UIButton *previousButton = [self makeButtonWithSymbol:@"backward.end.fill"
                                                   size:16.0
                                                 action:@selector(previousTapped:)];
    previousButton.accessibilityLabel = @"上一首";
    [self addSubview:previousButton];

    UIButton *nextButton = [self makeButtonWithSymbol:@"forward.end.fill"
                                               size:16.0
                                             action:@selector(nextTapped:)];
    nextButton.accessibilityLabel = @"下一首";
    [self addSubview:nextButton];

    _playButton = [[SpotifyPlayButton alloc] initWithDiameter:38.0];
    [_playButton addTarget:self
                    action:@selector(playTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_playButton];

    _progressTrack = [[UIView alloc] initWithFrame:CGRectZero];
    _progressTrack.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    [self addSubview:_progressTrack];

    _progressFill = [[UIView alloc] initWithFrame:CGRectZero];
    _progressFill.backgroundColor = [SpotifyTheme brandGreen];
    [_progressTrack addSubview:_progressFill];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(11.0);
        make.centerY.equalTo(self).offset(-1.0);
        make.width.height.mas_equalTo(44.0);
    }];
    [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-11.0);
        make.centerY.equalTo(self).offset(-1.0);
        make.width.height.mas_equalTo(38.0);
    }];
    [nextButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(_playButton.mas_left).offset(-2.0);
        make.centerY.equalTo(_playButton);
        make.width.height.mas_equalTo(32.0);
    }];
    [previousButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(nextButton.mas_left).offset(-2.0);
        make.centerY.equalTo(_playButton);
        make.width.height.mas_equalTo(32.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(10.0);
        make.right.lessThanOrEqualTo(previousButton.mas_left).offset(-6.0);
        make.top.equalTo(self).offset(14.0);
        make.height.mas_equalTo(16.0);
    }];
    [_artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(previousButton.mas_left).offset(-6.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(14.0);
    }];
    [_progressTrack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.bottom.equalTo(self);
        make.height.mas_equalTo(2.0);
    }];
}

- (UIButton *)makeButtonWithSymbol:(NSString *)symbol
                              size:(CGFloat)size
                            action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[SpotifyTheme symbolNamed:symbol
                                          size:size
                                        weight:UIImageSymbolWeightSemibold]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme primaryText];
    [button addTarget:self
                action:action
      forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.progressTrack.bounds) * self.progress;
    self.progressFill.frame = CGRectMake(0.0,
                                         0.0,
                                         width,
                                         CGRectGetHeight(self.progressTrack.bounds));
}

- (void)updateTrack:(SpotifyTrack *)track {
    [self.artworkView configureWithTrack:track];
    self.titleLabel.text = track.title;
    self.artistLabel.text = track.artist;
    self.accessibilityLabel =
        [NSString stringWithFormat:@"正在播放 %@，%@", track.title, track.artist];
}

- (void)updatePlaying:(BOOL)playing {
    [self.playButton setPlaying:playing animated:YES];
}

- (void)updateProgress:(CGFloat)progress {
    self.progress = MIN(1.0, MAX(0.0, progress));
    [self setNeedsLayout];
}

- (void)previousTapped:(id)sender {
    if (self.previousBlock) {
        self.previousBlock();
    }
}

- (void)playTapped:(id)sender {
    if (self.playBlock) {
        self.playBlock();
    }
}

- (void)nextTapped:(id)sender {
    if (self.nextBlock) {
        self.nextBlock();
    }
}

@end
