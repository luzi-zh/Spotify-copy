//
//  SpotifyShortcutTile.m
//  Spotify
//

#import "SpotifyShortcutTile.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyShortcutTile ()

@property (nonatomic, strong, readwrite) SpotifyTrack *track;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation SpotifyShortcutTile

- (instancetype)initWithTrack:(SpotifyTrack *)track {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _track = track;
        self.backgroundColor = [SpotifyTheme subtleSurface];
        self.clipsToBounds = YES;
        self.layer.cornerRadius = 6.0;

        _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
        _artworkView.layer.cornerRadius = 0.0;
        [_artworkView configureWithTrack:track];
        [self addSubview:_artworkView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = track.title;
        _titleLabel.textColor = [SpotifyTheme primaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:12.5 weight:UIFontWeightSemibold];
        _titleLabel.numberOfLines = 1;
        _titleLabel.adjustsFontSizeToFitWidth = YES;
        _titleLabel.minimumScaleFactor = 0.76;
        [self addSubview:_titleLabel];

        [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.top.bottom.equalTo(self);
            make.width.equalTo(self.mas_height);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(_artworkView.mas_right).offset(10.0);
            make.right.equalTo(self).offset(-10.0);
            make.centerY.equalTo(self);
            make.height.mas_equalTo(34.0);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityLabel = [NSString stringWithFormat:@"《%@》，%@", track.title, track.artist];
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [SpotifyTheme elevatedSurface] : [SpotifyTheme subtleSurface];
    self.alpha = highlighted ? 0.82 : 1.0;
}

@end
