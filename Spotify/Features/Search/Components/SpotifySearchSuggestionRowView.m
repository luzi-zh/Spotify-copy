//
//  SpotifySearchSuggestionRowView.m
//  Spotify
//

#import "SpotifySearchSuggestionRowView.h"
#import "SpotifySearchSuggestion.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchSuggestionRowView ()

@property (nonatomic, strong, readwrite) SpotifySearchSuggestion *suggestion;
@property (nonatomic, strong) UILabel *rankLabel;
@property (nonatomic, strong) UILabel *keywordLabel;
@property (nonatomic, strong) UILabel *detailLabel;
@property (nonatomic, strong) UIImageView *leadingIconView;
@property (nonatomic, strong) UIImageView *trailingIconView;
@property (nonatomic, strong) UIView *separatorView;

@end

@implementation SpotifySearchSuggestionRowView

- (instancetype)initWithSuggestion:(SpotifySearchSuggestion *)suggestion
                         showsRank:(BOOL)showsRank {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _suggestion = suggestion;
        [self buildViewWithShowsRank:showsRank];
    }
    return self;
}

- (void)buildViewWithShowsRank:(BOOL)showsRank {
    self.layer.cornerRadius = 6.0;

    if (showsRank) {
        _rankLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _rankLabel.text = [NSString stringWithFormat:@"%ld", (long)self.suggestion.rank];
        _rankLabel.textAlignment = NSTextAlignmentCenter;
        _rankLabel.font =
            [SpotifyTheme fontOfSize:13.0 weight:UIFontWeightBold];
        _rankLabel.textColor = self.suggestion.rank <= 3
            ? [SpotifyTheme brandGreen]
            : [SpotifyTheme tertiaryText];
        [self addSubview:_rankLabel];
    } else {
        _leadingIconView = [[UIImageView alloc] initWithImage:
            [SpotifyTheme symbolNamed:@"magnifyingglass"
                                size:14.0
                              weight:UIImageSymbolWeightSemibold]];
        _leadingIconView.tintColor = [SpotifyTheme secondaryText];
        _leadingIconView.contentMode = UIViewContentModeCenter;
        [self addSubview:_leadingIconView];
    }

    _keywordLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _keywordLabel.text = self.suggestion.keyword;
    _keywordLabel.textColor = [SpotifyTheme primaryText];
    _keywordLabel.font =
        [SpotifyTheme fontOfSize:14.0 weight:UIFontWeightMedium];
    _keywordLabel.numberOfLines = 1;
    [self addSubview:_keywordLabel];

    _detailLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _detailLabel.text = self.suggestion.detailText;
    _detailLabel.textColor = [SpotifyTheme tertiaryText];
    _detailLabel.font =
        [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightRegular];
    _detailLabel.textAlignment = NSTextAlignmentRight;
    _detailLabel.numberOfLines = 1;
    [self addSubview:_detailLabel];

    _trailingIconView = [[UIImageView alloc] initWithImage:
        [SpotifyTheme symbolNamed:@"arrow.up.left"
                            size:12.0
                          weight:UIImageSymbolWeightSemibold]];
    _trailingIconView.tintColor = [SpotifyTheme tertiaryText];
    _trailingIconView.contentMode = UIViewContentModeCenter;
    [self addSubview:_trailingIconView];

    _separatorView = [[UIView alloc] initWithFrame:CGRectZero];
    _separatorView.backgroundColor = [SpotifyTheme separator];
    [self addSubview:_separatorView];

    UIView *leadingView = showsRank ? self.rankLabel : self.leadingIconView;
    [leadingView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(4.0);
        make.centerY.equalTo(self);
        make.width.mas_equalTo(showsRank ? 28.0 : 24.0);
        make.height.mas_equalTo(24.0);
    }];
    [_trailingIconView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-3.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(20.0);
    }];
    [_detailLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(_trailingIconView.mas_left).offset(-7.0);
        make.centerY.equalTo(self);
        make.width.mas_lessThanOrEqualTo(@86.0);
    }];
    [_keywordLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(leadingView.mas_right).offset(5.0);
        make.right.lessThanOrEqualTo(_detailLabel.mas_left).offset(-8.0);
        make.centerY.equalTo(self);
        make.height.mas_equalTo(20.0);
    }];
    [_separatorView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_keywordLabel);
        make.right.bottom.equalTo(self);
        make.height.mas_equalTo(0.5);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel =
        [NSString stringWithFormat:@"%@，%@",
         self.suggestion.keyword, self.suggestion.detailText];
    self.accessibilityHint = @"搜索该关键词";
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor =
        highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
}

@end
