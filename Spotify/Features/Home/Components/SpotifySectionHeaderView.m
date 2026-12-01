//
//  SpotifySectionHeaderView.m
//  Spotify
//

#import "SpotifySectionHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySectionHeaderView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *seeAllButton;

@end

@implementation SpotifySectionHeaderView

- (instancetype)initWithTitle:(NSString *)title showsSeeAll:(BOOL)showsSeeAll {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = title;
        _titleLabel.textColor = [SpotifyTheme primaryText];
        _titleLabel.font = [SpotifyTheme fontOfSize:21.0 weight:UIFontWeightBold];
        [self addSubview:_titleLabel];

        _seeAllButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [_seeAllButton setTitle:@"查看全部" forState:UIControlStateNormal];
        [_seeAllButton setTitleColor:[SpotifyTheme secondaryText] forState:UIControlStateNormal];
        _seeAllButton.titleLabel.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
        _seeAllButton.hidden = !showsSeeAll;
        [_seeAllButton addTarget:self
                          action:@selector(seeAllTapped:)
                forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_seeAllButton];

        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.centerY.equalTo(self);
            make.right.lessThanOrEqualTo(_seeAllButton.mas_left).offset(-12.0);
        }];
        [_seeAllButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.centerY.equalTo(self);
            make.height.mas_equalTo(30.0);
        }];
        [self mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(28.0);
        }];
    }
    return self;
}

- (void)seeAllTapped:(UIButton *)sender {
    if (self.seeAllBlock) {
        self.seeAllBlock();
    }
}

@end
