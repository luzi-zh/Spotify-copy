//
//  SpotifyNowPlayingHeaderView.m
//  Spotify
//

#import "SpotifyNowPlayingHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@implementation SpotifyNowPlayingHeaderView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    UIButton *closeButton = [self makeButtonWithSymbol:@"chevron.down"
                                                action:@selector(closeTapped:)];
    closeButton.accessibilityLabel = @"关闭正在播放";
    [self addSubview:closeButton];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"正在播放";
    titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    titleLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    titleLabel.textAlignment = NSTextAlignmentCenter;
    [self addSubview:titleLabel];

    UIButton *moreButton = [self makeButtonWithSymbol:@"ellipsis"
                                               action:@selector(moreTapped:)];
    moreButton.accessibilityLabel = @"更多选项";
    [self addSubview:moreButton];

    [closeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.centerY.equalTo(self);
        make.width.height.mas_equalTo(38.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.center.equalTo(self);
        make.left.greaterThanOrEqualTo(closeButton.mas_right).offset(8.0);
        make.right.lessThanOrEqualTo(moreButton.mas_left).offset(-8.0);
    }];
    [moreButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.centerY.equalTo(self);
        make.width.height.mas_equalTo(38.0);
    }];
}

- (UIButton *)makeButtonWithSymbol:(NSString *)symbol action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    button.layer.cornerRadius = 19.0;
    button.clipsToBounds = YES;
    [button setImage:[SpotifyTheme symbolNamed:symbol
                                          size:16.0
                                        weight:UIImageSymbolWeightSemibold]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme primaryText];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)closeTapped:(id)sender {
    if (self.closeBlock) self.closeBlock();
}

- (void)moreTapped:(id)sender {
    if (self.moreBlock) self.moreBlock();
}

@end
