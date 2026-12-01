//
//  SpotifyAvatarView.m
//  Spotify
//

#import "SpotifyAvatarView.h"
#import "SpotifyImageLoader.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>
#import <SDWebImage/SDWebImage.h>

@interface SpotifyAvatarView ()

@property (nonatomic, strong) UIView *clipContainer;
@property (nonatomic, strong) UILabel *initialLabel;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UIView *editBadgeView;
@property (nonatomic, strong) UIImageView *editBadgeIcon;

@end

@implementation SpotifyAvatarView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.userInteractionEnabled = NO;
    self.clipsToBounds = NO;

    _clipContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _clipContainer.backgroundColor = [SpotifyTheme subtleSurface];
    _clipContainer.clipsToBounds = YES;
    _clipContainer.layer.borderWidth = 0.5;
    [self addSubview:_clipContainer];

    _initialLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _initialLabel.text = @"我";
    _initialLabel.textColor = [SpotifyTheme primaryText];
    _initialLabel.font = [SpotifyTheme fontOfSize:16.0 weight:UIFontWeightBold];
    _initialLabel.textAlignment = NSTextAlignmentCenter;
    [_clipContainer addSubview:_initialLabel];

    _imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _imageView.contentMode = UIViewContentModeScaleAspectFill;
    _imageView.clipsToBounds = YES;
    _imageView.hidden = YES;
    [_clipContainer addSubview:_imageView];

    _editBadgeView = [[UIView alloc] initWithFrame:CGRectZero];
    _editBadgeView.backgroundColor = [SpotifyTheme elevatedSurface];
    _editBadgeView.layer.borderWidth = 1.0;
    _editBadgeView.hidden = YES;
    [self addSubview:_editBadgeView];

    _editBadgeIcon = [[UIImageView alloc] initWithFrame:CGRectZero];
    _editBadgeIcon.tintColor = [SpotifyTheme primaryText];
    _editBadgeIcon.contentMode = UIViewContentModeScaleAspectFit;
    [_editBadgeView addSubview:_editBadgeIcon];

    [_clipContainer mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(self);
    }];
    [_initialLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(_clipContainer);
    }];
    [_imageView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(_clipContainer);
    }];

    [self updateLayerColors];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat side = MIN(CGRectGetWidth(self.bounds), CGRectGetHeight(self.bounds));
    self.clipContainer.layer.cornerRadius = side / 2.0;

    CGFloat fontSize = MAX(13.0, round(side * 0.38));
    if (fabs(self.initialLabel.font.pointSize - fontSize) > 0.5) {
        self.initialLabel.font =
            [SpotifyTheme fontOfSize:fontSize weight:UIFontWeightBold];
    }

    if (!self.editBadgeView.hidden && side > 0.0) {
        CGFloat badgeSide = MAX(18.0, MIN(24.0, round(side * 0.34)));
        self.editBadgeView.frame =
            CGRectMake(CGRectGetWidth(self.bounds) - badgeSide + 2.0,
                       CGRectGetHeight(self.bounds) - badgeSide + 2.0,
                       badgeSide,
                       badgeSide);
        self.editBadgeView.layer.cornerRadius = badgeSide / 2.0;
        CGFloat iconSide = round(badgeSide * 0.54);
        self.editBadgeIcon.image =
            [SpotifyTheme symbolNamed:@"camera.fill"
                                 size:iconSide
                               weight:UIImageSymbolWeightSemibold];
        self.editBadgeIcon.frame =
            CGRectMake((badgeSide - iconSide) / 2.0,
                       (badgeSide - iconSide) / 2.0,
                       iconSide,
                       iconSide);
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    if ([self.traitCollection hasDifferentColorAppearanceComparedToTraitCollection:previousTraitCollection]) {
        [self updateLayerColors];
    }
}

- (void)updateLayerColors {
    self.clipContainer.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
    self.editBadgeView.layer.borderColor =
        [[SpotifyTheme background] resolvedColorWithTraitCollection:self.traitCollection].CGColor;
}

- (void)setShowsEditBadge:(BOOL)showsEditBadge {
    _showsEditBadge = showsEditBadge;
    self.editBadgeView.hidden = !showsEditBadge;
    [self setNeedsLayout];
}

- (void)configureWithDisplayName:(nullable NSString *)displayName
                     avatarImage:(nullable UIImage *)avatarImage
                 avatarURLString:(nullable NSString *)avatarURLString {
    NSString *trimmedName = [displayName
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    self.initialLabel.text = trimmedName.length > 0
        ? [[trimmedName substringToIndex:1] uppercaseString]
        : @"我";

    if (avatarImage != nil) {
        [self.imageView sd_cancelCurrentImageLoad];
        self.imageView.image = avatarImage;
        self.imageView.hidden = NO;
        self.initialLabel.hidden = YES;
        return;
    }

    NSURL *avatarURL = [SpotifyImageLoader normalizedURLFromString:avatarURLString];
    if (avatarURL != nil) {
        if ([self.imageView.sd_imageURL isEqual:avatarURL] &&
            self.imageView.image != nil) {
            self.imageView.hidden = NO;
            self.initialLabel.hidden = YES;
            return;
        }
        self.imageView.image = nil;
        self.imageView.hidden = YES;
        self.initialLabel.hidden = NO;

        __weak typeof(self) weakSelf = self;
        SDWebImageContext *context = @{
            SDWebImageContextCustomManager : [SpotifyImageLoader sharedLoader].imageManager
        };
        [self.imageView sd_setImageWithURL:avatarURL
                          placeholderImage:nil
                                   options:SDWebImageRetryFailed
                                   context:context
                                  progress:nil
                                 completed:^(UIImage * _Nullable image,
                                             NSError * _Nullable error,
                                             SDImageCacheType cacheType,
                                             NSURL * _Nullable imageURL) {
            (void)error;
            (void)cacheType;
            (void)imageURL;
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }
            if (image != nil) {
                self.imageView.hidden = NO;
                self.initialLabel.hidden = YES;
            } else {
                self.imageView.hidden = YES;
                self.initialLabel.hidden = NO;
            }
        }];
        return;
    }

    [self.imageView sd_cancelCurrentImageLoad];
    self.imageView.image = nil;
    self.imageView.hidden = YES;
    self.initialLabel.hidden = NO;
}

@end
