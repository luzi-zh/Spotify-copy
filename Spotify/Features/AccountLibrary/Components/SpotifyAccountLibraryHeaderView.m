//
//  SpotifyAccountLibraryHeaderView.m
//  Spotify
//

#import "SpotifyAccountLibraryHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountLibraryHeaderView ()

@property (nonatomic, strong) UILabel *subtitleLabel;

@end

@implementation SpotifyAccountLibraryHeaderView

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                 showsCreate:(BOOL)showsCreate {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildViewWithTitle:title
                        subtitle:subtitle
                    showsCreate:showsCreate];
    }
    return self;
}

- (void)buildViewWithTitle:(NSString *)title
                  subtitle:(NSString *)subtitle
              showsCreate:(BOOL)showsCreate {
    UIButton *backButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [backButton setImage:[SpotifyTheme symbolNamed:@"chevron.left"
                                              size:18.0
                                            weight:UIImageSymbolWeightSemibold]
                forState:UIControlStateNormal];
    backButton.tintColor = [SpotifyTheme primaryText];
    backButton.backgroundColor = [SpotifyTheme subtleSurface];
    backButton.layer.cornerRadius = 17.0;
    backButton.accessibilityLabel = @"返回账户";
    [backButton addTarget:self
                   action:@selector(backTapped:)
         forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:backButton];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = title;
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:25.0 weight:UIFontWeightHeavy];
    [self addSubview:titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _subtitleLabel.text = subtitle;
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font =
        [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightRegular];
    [self addSubview:_subtitleLabel];

    UIButton *createButton = nil;
    if (showsCreate) {
        createButton = [UIButton buttonWithType:UIButtonTypeSystem];
        [createButton setImage:[SpotifyTheme symbolNamed:@"plus"
                                                   size:17.0
                                                 weight:UIImageSymbolWeightSemibold]
                      forState:UIControlStateNormal];
        createButton.tintColor = [SpotifyTheme primaryText];
        createButton.backgroundColor = [SpotifyTheme subtleSurface];
        createButton.layer.cornerRadius = 17.0;
        createButton.accessibilityLabel = @"新建歌单";
        [createButton addTarget:self
                         action:@selector(createTapped:)
               forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:createButton];
    }

    [backButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.equalTo(self);
        make.width.height.mas_equalTo(34.0);
    }];
    if (createButton) {
        [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(backButton.mas_right).offset(11.0);
            make.centerY.equalTo(backButton);
            make.height.mas_equalTo(31.0);
            make.right.lessThanOrEqualTo(createButton.mas_left).offset(-10.0);
        }];
        [createButton mas_makeConstraints:^(MASConstraintMaker *make) {
            make.right.equalTo(self);
            make.centerY.equalTo(backButton);
            make.width.height.mas_equalTo(34.0);
        }];
    } else {
        [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.equalTo(backButton.mas_right).offset(11.0);
            make.centerY.equalTo(backButton);
            make.height.mas_equalTo(31.0);
            make.right.equalTo(self);
        }];
    }
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self);
        make.top.equalTo(backButton.mas_bottom).offset(9.0);
        make.bottom.equalTo(self);
    }];
}

- (void)updateSubtitle:(NSString *)subtitle {
    self.subtitleLabel.text = subtitle;
}

- (void)backTapped:(id)sender {
    if (self.backBlock) {
        self.backBlock();
    }
}

- (void)createTapped:(id)sender {
    if (self.createBlock) {
        self.createBlock();
    }
}

@end
