//
//  SpotifyLyricsHeaderView.m
//  Spotify
//

#import "SpotifyLyricsHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@implementation SpotifyLyricsHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    closeButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.09];
    closeButton.layer.cornerRadius = 18.0;
    closeButton.tintColor = [SpotifyTheme primaryText];
    closeButton.accessibilityLabel = @"关闭歌词";
    [closeButton setImage:[SpotifyTheme symbolNamed:@"chevron.down"
                                               size:16.0
                                             weight:UIImageSymbolWeightSemibold]
                 forState:UIControlStateNormal];
    [closeButton addTarget:self
                    action:@selector(closeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:closeButton];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"歌词";
    titleLabel.textColor = [SpotifyTheme secondaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightBold];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    [self addSubview:titleLabel];

    [closeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(self);
        make.width.height.mas_equalTo(36.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self);
        make.left.greaterThanOrEqualTo(closeButton.mas_right).offset(8.0);
        make.right.lessThanOrEqualTo(self).offset(-48.0);
    }];
}

- (void)closeTapped:(id)sender {
    if (self.closeBlock) {
        self.closeBlock();
    }
}

@end
