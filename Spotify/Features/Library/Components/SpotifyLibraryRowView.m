//
//  SpotifyLibraryRowView.m
//  Spotify
//

#import "SpotifyLibraryRowView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyLibraryRowView ()

@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UIImageView *chevronView;
@property (nonatomic, strong) UIView *separatorView;

@end

@implementation SpotifyLibraryRowView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.layer.cornerRadius = 6.0;

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 5.0;
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 1;
    [self addSubview:_subtitleLabel];

    _chevronView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"chevron.right"
                            size:14.0
                          weight:UIImageSymbolWeightSemibold]];
    _chevronView.tintColor = [SpotifyTheme tertiaryText];
    _chevronView.contentMode = UIViewContentModeCenter;
    [self addSubview:_chevronView];

    _separatorView = [[UIView alloc] initWithFrame:CGRectZero];
    _separatorView.backgroundColor = [SpotifyTheme separator];
    [self addSubview:_separatorView];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(4.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(58.0);
    }];
    [_chevronView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(34.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(12.0);
        make.right.lessThanOrEqualTo(_chevronView.mas_left).offset(-6.0);
        make.top.equalTo(self).offset(17.0);
        make.height.mas_equalTo(19.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(_chevronView.mas_left).offset(-6.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(3.0);
        make.height.mas_equalTo(16.0);
    }];
    [_separatorView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.bottom.equalTo(self);
        make.height.mas_equalTo(0.5);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
}

- (void)configureWithTrack:(SpotifyTrack *)track subtitle:(NSString *)subtitle {
    self.track = track;
    [self.artworkView configureWithTrack:track];
    self.titleLabel.text = track.title;
    self.subtitleLabel.text = subtitle;
    self.accessibilityLabel = [NSString stringWithFormat:@"%@，%@", track.title, subtitle];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
}

@end
