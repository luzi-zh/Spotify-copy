//
//  SpotifyCategoryTile.m
//  Spotify
//

#import "SpotifyCategoryTile.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyCategoryTile ()

@property (nonatomic, copy, readwrite) NSString *categoryTitle;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;

@end

@implementation SpotifyCategoryTile

- (instancetype)initWithTitle:(NSString *)title
                   background:(UIColor *)background
                 paletteIndex:(NSInteger)paletteIndex {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _categoryTitle = [title copy];
        self.backgroundColor = background;
        self.clipsToBounds = YES;
        self.layer.cornerRadius = 8.0;

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = title;
        _titleLabel.textColor = UIColor.whiteColor;
        _titleLabel.font = [SpotifyTheme fontOfSize:18.0 weight:UIFontWeightBold];
        _titleLabel.numberOfLines = 2;
        [self addSubview:_titleLabel];

        _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
        _artworkView.paletteIndex = paletteIndex;
        _artworkView.layer.cornerRadius = 4.0;
        _artworkView.transform = CGAffineTransformMakeRotation(M_PI / 7.5);
        _artworkView.layer.shadowColor = UIColor.blackColor.CGColor;
        _artworkView.layer.shadowOpacity = 0.20;
        _artworkView.layer.shadowRadius = 6.0;
        [self addSubview:_artworkView];

        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(self).offset(13.0);
            make.top.equalTo(self).offset(13.0);
            make.right.lessThanOrEqualTo(self).offset(-10.0);
        }];
        [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self).offset(-8.0);
            make.bottom.equalTo(self).offset(-9.0);
            make.width.height.mas_equalTo(58.0);
        }];

        self.isAccessibilityElement = YES;
        self.accessibilityLabel = [NSString stringWithFormat:@"浏览%@", title];
        self.accessibilityTraits = UIAccessibilityTraitButton;
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.alpha = highlighted ? 0.72 : 1.0;
        self.transform = highlighted
            ? CGAffineTransformMakeScale(0.98, 0.98)
            : CGAffineTransformIdentity;
    }];
}

@end
