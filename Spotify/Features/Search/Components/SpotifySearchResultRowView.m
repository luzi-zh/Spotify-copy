//
//  SpotifySearchResultRowView.m
//  Spotify
//

#import "SpotifySearchResultRowView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifySearchResultRowView ()

@property (nonatomic, strong, readwrite) SpotifySearchResult *result;
@property (nonatomic, strong) SpotifyArtworkView *artworkView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *typeLabel;
@property (nonatomic, strong) UIImageView *actionView;
@property (nonatomic, strong) UIView *separatorView;

@end

@implementation SpotifySearchResultRowView

- (instancetype)initWithResult:(SpotifySearchResult *)result {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _result = result;
        [self buildView];
    }
    return self;
}

- (void)buildView {
    SpotifyTrack *track = self.result.track;
    self.layer.cornerRadius = 7.0;

    _artworkView = [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    _artworkView.layer.cornerRadius = 5.0;
    [_artworkView configureWithTrack:track];
    [self addSubview:_artworkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = track.title;
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightSemibold];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    if ([self.result.typeTitle isEqualToString:@"艺人"]) {
        _subtitleLabel.text = @"艺人主页与热门作品";
    } else if ([track.artist isEqualToString:self.result.typeTitle]) {
        _subtitleLabel.text = @"查看热门内容";
    } else {
        _subtitleLabel.text = track.artist;
    }
    _subtitleLabel.textColor = [SpotifyTheme secondaryText];
    _subtitleLabel.font = [SpotifyTheme fontOfSize:11.5 weight:UIFontWeightRegular];
    _subtitleLabel.numberOfLines = 1;
    [self addSubview:_subtitleLabel];

    _typeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _typeLabel.text = self.result.typeTitle;
    _typeLabel.textColor = [SpotifyTheme secondaryText];
    _typeLabel.font = [SpotifyTheme fontOfSize:9.0 weight:UIFontWeightBold];
    _typeLabel.textAlignment = NSTextAlignmentCenter;
    _typeLabel.backgroundColor = [SpotifyTheme subtleSurface];
    _typeLabel.layer.cornerRadius = 8.0;
    _typeLabel.clipsToBounds = YES;
    [self addSubview:_typeLabel];

    _actionView = [[UIImageView alloc] initWithFrame:CGRectZero];
    NSString *symbol = self.result.kind == SpotifySearchResultKindTrack
        ? @"play.fill"
        : @"chevron.right";
    _actionView.image = [SpotifyTheme symbolNamed:symbol
                                             size:14.0
                                           weight:UIImageSymbolWeightSemibold];
    _actionView.tintColor = self.result.kind == SpotifySearchResultKindTrack
        ? [SpotifyTheme brandGreen]
        : [SpotifyTheme tertiaryText];
    _actionView.contentMode = UIViewContentModeCenter;
    [self addSubview:_actionView];

    _separatorView = [[UIView alloc] initWithFrame:CGRectZero];
    _separatorView.backgroundColor = [SpotifyTheme separator];
    [self addSubview:_separatorView];

    [_artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(4.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(48.0);
    }];
    [_actionView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-3.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(28.0);
    }];
    [_typeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(_actionView.mas_left).offset(-7.0);
        make.centerY.equalTo(self);
        make.width.mas_greaterThanOrEqualTo(38.0);
        make.height.mas_equalTo(18.0);
    }];
    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_artworkView.mas_right).offset(12.0);
        make.right.lessThanOrEqualTo(_typeLabel.mas_left).offset(-8.0);
        make.top.equalTo(self).offset(9.0);
        make.height.mas_equalTo(19.0);
    }];
    [_subtitleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.lessThanOrEqualTo(_typeLabel.mas_left).offset(-8.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(16.0);
    }];
    [_separatorView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(_titleLabel);
        make.right.bottom.equalTo(self);
        make.height.mas_equalTo(0.5);
    }];

    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel =
        [NSString stringWithFormat:@"%@，%@，%@",
         self.result.typeTitle, track.title, track.artist];
    self.accessibilityHint = self.result.kind == SpotifySearchResultKindTrack
        ? @"立即播放"
        : @"打开内容";
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor =
        highlighted ? [SpotifyTheme subtleSurface] : UIColor.clearColor;
}

@end
