//
//  SpotifyMusicCardView.m
//  Spotify
//

#import "SpotifyMusicCardView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyMusicCardView ()

@property (nonatomic, strong, readwrite) SpotifyTrack *track;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation SpotifyMusicCardView

- (instancetype)initWithTrack:(SpotifyTrack *)track {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _track = track;

        _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
        _artworkView.layer.cornerRadius = 7.0;
        [_artworkView configureWithTrack:track];
        _artworkView.showsCaption = YES;
        [self addSubview:_artworkView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = track.title;
        _titleLabel.textColor = [SpotifyTheme primaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightSemibold];
        _titleLabel.numberOfLines = 1;
        [self addSubview:_titleLabel];

        _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _subtitleLabel.text = track.artist;
        _subtitleLabel.textColor = [SpotifyTheme secondaryText];
        _subtitleLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightRegular];
        _subtitleLabel.numberOfLines = 1;
        [self addSubview:_subtitleLabel];

        [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.left.right.equalTo(self);
            make.height.equalTo(_artworkView.mas_width);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(_artworkView.mas_bottom).offset(9.0);
            make.left.right.equalTo(self);
            make.height.mas_equalTo(18.0);
        }];
        [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(_titleLabel.mas_bottom).offset(2.0);
            make.left.right.equalTo(self);
            make.height.mas_equalTo(16.0);
            make.bottom.lessThanOrEqualTo(self);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityLabel = [NSString stringWithFormat:@"《%@》，%@", track.title, track.artist];
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.13
                          delay:0.0
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.alpha = highlighted ? 0.72 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.98, 0.98)
            : CGAffineTransformIdentity;
    } completion:nil];
}

@end
