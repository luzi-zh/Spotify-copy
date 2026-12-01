//
//  SpotifyDetailSongRowView.m
//  Spotify
//

#import "SpotifyDetailSongRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyDetailSongRowView ()

@property (nonatomic, strong, readwrite) SpotifyTrack *track;
@property (nonatomic, strong) UILabel *indexLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *durationLabel;

@end

@implementation SpotifyDetailSongRowView

- (instancetype)initWithTrack:(SpotifyTrack *)track index:(NSInteger)index {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _track = track;
        self.layer.cornerRadius = 6.0;

        _indexLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _indexLabel.text = [NSString stringWithFormat:@"%ld", (long)(index + 1)];
        _indexLabel.textColor = [SpotifyTheme tertiaryText];
        _indexLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightMedium];
        _indexLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_indexLabel];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = track.title;
        _titleLabel.textColor = [SpotifyTheme primaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightSemibold];
        _titleLabel.numberOfLines = 1;
        [self addSubview:_titleLabel];

        _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _artistLabel.text = track.artist;
        _artistLabel.textColor = [SpotifyTheme secondaryText];
        _artistLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
        _artistLabel.numberOfLines = 1;
        [self addSubview:_artistLabel];

        _durationLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _durationLabel.textColor = [SpotifyTheme tertiaryText];
        _durationLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightMedium];
        _durationLabel.textAlignment = NSTextAlignmentRight;
        _durationLabel.text = [NSString stringWithFormat:@"%ld:%02ld",
                               (long)(track.durationSeconds / 60),
                               (long)(track.durationSeconds % 60)];
        [self addSubview:_durationLabel];

        UIImageView *moreIcon = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:@"ellipsis" size:16.0 weight:UIImageSymbolWeightSemibold]];
        moreIcon.tintColor = [SpotifyTheme tertiaryText];
        moreIcon.contentMode = UIViewContentModeCenter;
        [self addSubview:moreIcon];

        UIView *separator = [[UIView alloc] initWithFrame:CGRectZero];
        separator.backgroundColor = [SpotifyTheme separator];
        [self addSubview:separator];

        [_indexLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.centerY.equalTo(self);
            make.width.mas_equalTo(22.0);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_indexLabel.mas_right).offset(8.0);
            make.right.lessThanOrEqualTo(_durationLabel.mas_left).offset(-8.0);
            make.top.equalTo(self).offset(12.0);
            make.height.mas_equalTo(19.0);
        }];
        [_artistLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_titleLabel);
            make.right.lessThanOrEqualTo(_durationLabel.mas_left).offset(-8.0);
            make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
            make.height.mas_equalTo(15.0);
        }];
        [moreIcon mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.centerY.equalTo(self);
            make.width.height.mas_equalTo(28.0);
        }];
        [_durationLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(moreIcon.mas_left).offset(-2.0);
            make.centerY.equalTo(self);
            make.width.mas_equalTo(38.0);
        }];
        [separator mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_indexLabel.mas_right).offset(8.0);
            make.right.bottom.equalTo(self);
            make.height.mas_equalTo(0.5);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        self.accessibilityLabel =
            [NSString stringWithFormat:@"第%ld首，%@，%@", (long)(index + 1), track.title, track.artist];
    }
    return self;
}

- (void)setCurrent:(BOOL)current {
    self.titleLabel.textColor = current ? [SpotifyTheme brandGreen] : [SpotifyTheme primaryText];
    self.indexLabel.textColor = current ? [SpotifyTheme brandGreen] : [SpotifyTheme tertiaryText];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
}

@end
