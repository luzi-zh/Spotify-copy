//
//  SpotifySearchResultsHeaderView.m
//  Spotify
//

#import "SpotifySearchResultsHeaderView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchResultsHeaderView ()

@property (nonatomic, strong) UILabel *queryLabel;
@property (nonatomic, strong) UILabel *resultCountLabel;

@end

@implementation SpotifySearchResultsHeaderView

- (instancetype)initWithQuery:(NSString *)query {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        [self buildViewWithQuery:query];
    }
    return self;
}

- (void)buildViewWithQuery:(NSString *)query {
    UIButton *backButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [backButton setImage:[SpotifyTheme symbolNamed:@"chevron.left"
                                              size:18.0
                                            weight:UIImageSymbolWeightSemibold]
                forState:UIControlStateNormal];
    backButton.tintColor = [SpotifyTheme primaryText];
    backButton.backgroundColor = [SpotifyTheme subtleSurface];
    backButton.layer.cornerRadius = 17.0;
    backButton.accessibilityLabel = @"返回搜索";
    [backButton addTarget:self
                   action:@selector(backTapped:)
         forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:backButton];

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    titleLabel.text = @"搜索结果";
    titleLabel.textColor = [SpotifyTheme primaryText];
    titleLabel.font = [SpotifyTheme fontOfSize:25.0 weight:UIFontWeightHeavy];
    [self addSubview:titleLabel];

    UIView *queryPill = [[UIView alloc] initWithFrame:CGRectZero];
    queryPill.backgroundColor = [SpotifyTheme subtleSurface];
    queryPill.layer.cornerRadius = 9.0;
    [self addSubview:queryPill];

    UIImageView *searchIcon = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"magnifyingglass"
                            size:15.0
                          weight:UIImageSymbolWeightSemibold]];
    searchIcon.tintColor = [SpotifyTheme secondaryText];
    searchIcon.contentMode = UIViewContentModeCenter;
    [queryPill addSubview:searchIcon];

    _queryLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _queryLabel.textColor = [SpotifyTheme primaryText];
    _queryLabel.font = [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightSemibold];
    _queryLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [queryPill addSubview:_queryLabel];

    _resultCountLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _resultCountLabel.textColor = [SpotifyTheme secondaryText];
    _resultCountLabel.font =
        [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightMedium];
    [self addSubview:_resultCountLabel];

    [backButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.equalTo(self);
        make.width.height.mas_equalTo(34.0);
    }];
    [titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(backButton.mas_right).offset(11.0);
        make.centerY.equalTo(backButton);
        make.right.equalTo(self);
        make.height.mas_equalTo(31.0);
    }];
    [queryPill mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self);
        make.top.equalTo(backButton.mas_bottom).offset(12.0);
        make.height.mas_equalTo(38.0);
    }];
    [searchIcon mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(queryPill).offset(12.0);
        make.centerY.equalTo(queryPill);
        make.width.height.mas_equalTo(20.0);
    }];
    [_queryLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(searchIcon.mas_right).offset(8.0);
        make.right.equalTo(queryPill).offset(-12.0);
        make.top.bottom.equalTo(queryPill);
    }];
    [_resultCountLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self);
        make.top.equalTo(queryPill.mas_bottom).offset(5.0);
        make.right.equalTo(self);
        make.height.mas_equalTo(15.0);
    }];
    [self updateWithQuery:query];
}

- (void)updateWithQuery:(NSString *)query {
    self.queryLabel.text = query;
    self.queryLabel.accessibilityLabel =
        [NSString stringWithFormat:@"搜索词，%@", query];
}

- (void)updateResultCount:(NSInteger)resultCount {
    self.resultCountLabel.text =
        [NSString stringWithFormat:@"%ld 个结果", (long)resultCount];
}

- (void)backTapped:(id)sender {
    if (self.backBlock) {
        self.backBlock();
    }
}

@end
