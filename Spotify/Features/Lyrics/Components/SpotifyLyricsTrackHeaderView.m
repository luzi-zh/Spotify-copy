//
//  SpotifyLyricsTrackHeaderView.m
//  Spotify
//

#import "SpotifyLyricsTrackHeaderView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyLyricsTrackHeaderView ()

@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation SpotifyLyricsTrackHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 8.0;
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:19.0 weight:UIFontWeightHeavy];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.textColor = [SpotifyTheme secondaryText];
    _artistLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightRegular];
    _artistLabel.numberOfLines = 1;
    [self addSubview:_artistLabel];

    _statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _statusLabel.textColor = [SpotifyTheme secondaryText];
    _statusLabel.font = [SpotifyTheme fontOfSize:9.5 weight:UIFontWeightBold];
    _statusLabel.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    _statusLabel.layer.cornerRadius = 9.0;
    _statusLabel.clipsToBounds = YES;
    _statusLabel.textAlignment = NSTextAlignmentCenter;
    _statusLabel.text = @"正在加载";
    [self addSubview:_statusLabel];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(self);
        make.width.height.mas_equalTo(54.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(12.0);
        make.right.lessThanOrEqualTo(_statusLabel.mas_left).offset(-8.0);
        make.top.equalTo(self).offset(9.0);
        make.height.mas_equalTo(24.0);
    }];
    [_artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(_statusLabel.mas_left).offset(-8.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(18.0);
    }];
    [_statusLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self);
        make.centerY.equalTo(self);
        make.height.mas_equalTo(18.0);
        make.width.mas_greaterThanOrEqualTo(58.0);
    }];
}

- (void)updateTrack:(SpotifyTrack *)track {
    [self.artworkView configureWithTrack:track];
    self.artworkView.caption = track.artworkTitle;
    self.artworkView.showsCaption = YES;
    self.titleLabel.text = track.title;
    self.artistLabel.text = track.artist;
    self.accessibilityLabel =
        [NSString stringWithFormat:@"%@，%@", track.title, track.artist];
}

- (void)updateStatusText:(NSString *)statusText {
    self.statusLabel.text = statusText;
    self.statusLabel.accessibilityLabel = statusText;
}

@end
