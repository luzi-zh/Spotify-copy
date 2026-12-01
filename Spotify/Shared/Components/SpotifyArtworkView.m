//
//  SpotifyArtworkView.m
//  Spotify
//

#import "SpotifyArtworkView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyImageLoader.h"
#import "SpotifyTheme.h"
#import <SDWebImage/SDWebImage.h>

@interface SpotifyArtworkView ()

@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UIImageView *remoteImageView;
@property (nonatomic, strong) UIImageView *notePlaceholderView;
@property (nonatomic, strong) UILabel *captionLabel;
@property (nonatomic, strong) UILabel *demoBadgeLabel;

@end

@implementation SpotifyArtworkView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.clipsToBounds = YES;
    self.layer.cornerRadius = 6.0;
    self.userInteractionEnabled = NO;

    _gradientLayer = [CAGradientLayer layer];
    _gradientLayer.startPoint = CGPointMake(0.1, 0.05);
    _gradientLayer.endPoint = CGPointMake(0.9, 0.95);
    [self.layer addSublayer:_gradientLayer];

    _notePlaceholderView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _notePlaceholderView.contentMode = UIViewContentModeCenter;
    _notePlaceholderView.tintColor = [UIColor colorWithWhite:1.0 alpha:0.30];
    [self addSubview:_notePlaceholderView];

    _remoteImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _remoteImageView.contentMode = UIViewContentModeScaleAspectFill;
    _remoteImageView.clipsToBounds = YES;
    _remoteImageView.hidden = YES;
    [self addSubview:_remoteImageView];

    _captionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _captionLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];
    _captionLabel.font = [SpotifyTheme fontOfSize:8.0 weight:UIFontWeightBold];
    _captionLabel.numberOfLines = 1;
    _captionLabel.hidden = YES;
    [self addSubview:_captionLabel];

    _demoBadgeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _demoBadgeLabel.text = SpotifyCopyDemoBadge;
    _demoBadgeLabel.textColor = [SpotifyTheme colorWithHex:0x121212 alpha:1.0];
    _demoBadgeLabel.backgroundColor = [SpotifyTheme colorWithHex:0xF4C542 alpha:0.95];
    _demoBadgeLabel.font = [SpotifyTheme fontOfSize:9.0 weight:UIFontWeightBold];
    _demoBadgeLabel.textAlignment = NSTextAlignmentCenter;
    _demoBadgeLabel.layer.cornerRadius = 5.0;
    _demoBadgeLabel.clipsToBounds = YES;
    _demoBadgeLabel.hidden = YES;
    [self addSubview:_demoBadgeLabel];

    _paletteIndex = 0;
    _mark = @"✦";
    [self refreshPalette];
}

- (void)layoutSubviews {
    [super layoutSubviews];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.gradientLayer.frame = self.bounds;
    [CATransaction commit];
    self.remoteImageView.frame = self.bounds;

    CGFloat side = MIN(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds));
    self.notePlaceholderView.frame = self.bounds;
    self.notePlaceholderView.image = [SpotifyTheme symbolNamed:@"music.note"
                                                        size:MAX(12.0, side * 0.28)
                                                      weight:UIImageSymbolWeightMedium];

    self.captionLabel.frame = CGRectMake(side * 0.09,
                                         CGRectGetHeight(self.bounds) - side * 0.19,
                                         CGRectGetWidth(self.bounds) - side * 0.18,
                                         side * 0.11);
    self.captionLabel.font = [SpotifyTheme fontOfSize:MAX(7.0, side * 0.065)
                                                weight:UIFontWeightBold];

    CGFloat badgeWidth = MIN(34.0, MAX(24.0, side * 0.34));
    CGFloat badgeHeight = MIN(16.0, MAX(12.0, side * 0.16));
    CGFloat inset = MAX(3.0, side * 0.05);
    self.demoBadgeLabel.frame = CGRectMake(CGRectGetWidth(self.bounds) - badgeWidth - inset,
                                           inset,
                                           badgeWidth,
                                           badgeHeight);
    self.demoBadgeLabel.font = [SpotifyTheme fontOfSize:MAX(7.0, badgeHeight * 0.58)
                                                 weight:UIFontWeightBold];
    self.demoBadgeLabel.layer.cornerRadius = badgeHeight * 0.35;
}

- (void)setPaletteIndex:(NSInteger)paletteIndex {
    _paletteIndex = paletteIndex;
    [self refreshPalette];
}

- (void)setMark:(NSString *)mark {
    _mark = [mark copy];
}

- (void)setCaption:(NSString *)caption {
    _caption = [caption copy];
    self.captionLabel.text = [_caption uppercaseString];
}

- (void)setShowsCaption:(BOOL)showsCaption {
    _showsCaption = showsCaption;
    [self updatePlaceholderVisibility];
}

- (void)refreshPalette {
    NSArray<UIColor *> *palette = [SpotifyTheme paletteForIndex:self.paletteIndex];
    self.gradientLayer.colors = @[
        (id)palette[0].CGColor,
        (id)palette[1].CGColor,
        (id)palette[2].CGColor
    ];
    self.gradientLayer.locations = @[@0.0, @0.56, @1.0];
}

- (void)configureWithTrack:(SpotifyTrack *)track {
    self.paletteIndex = track.paletteIndex;
    self.caption = track.artworkTitle;
    self.demoBadgeLabel.hidden = !track.isDemo;

    NSURL *artworkURL = [SpotifyImageLoader normalizedURLFromString:track.artworkURLString];
    if (artworkURL == nil) {
        [self.remoteImageView sd_cancelCurrentImageLoad];
        self.remoteImageView.image = nil;
        [self updatePlaceholderVisibility];
        return;
    }

    if ([self.remoteImageView.sd_imageURL isEqual:artworkURL] &&
        self.remoteImageView.image != nil) {
        [self updatePlaceholderVisibility];
        return;
    }

    self.remoteImageView.image = nil;
    [self updatePlaceholderVisibility];

    __weak typeof(self) weakSelf = self;
    SDWebImageContext *context = @{
        SDWebImageContextCustomManager : [SpotifyImageLoader sharedLoader].imageManager
    };
    [self.remoteImageView sd_setImageWithURL:artworkURL
                            placeholderImage:nil
                                     options:SDWebImageRetryFailed
                                     context:context
                                    progress:nil
                                   completed:^(UIImage * _Nullable image,
                                               NSError * _Nullable error,
                                               SDImageCacheType cacheType,
                                               NSURL * _Nullable imageURL) {
        (void)error;
        (void)imageURL;
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        BOOL wasHidden = self.remoteImageView.hidden;
        if (image != nil && wasHidden && cacheType == SDImageCacheTypeNone) {
            self.remoteImageView.alpha = 0.0;
            [self updatePlaceholderVisibility];
            [UIView animateWithDuration:0.20 animations:^{
                self.remoteImageView.alpha = 1.0;
            }];
        } else {
            self.remoteImageView.alpha = 1.0;
            [self updatePlaceholderVisibility];
        }
    }];
}

- (void)updatePlaceholderVisibility {
    BOOL hasRemoteImage = self.remoteImageView.image != nil;
    self.remoteImageView.hidden = !hasRemoteImage;
    self.notePlaceholderView.hidden = hasRemoteImage;
    self.captionLabel.hidden = hasRemoteImage || !self.showsCaption;
}

@end
