//
//  SpotifyAccountFollowingRowView.m
//  Spotify
//

#import "SpotifyAccountFollowingRowView.h"
#import "SpotifyArtworkView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountFollowingRowView ()

@property (nonatomic, strong, readwrite) SpotifyTrack *artist;
@property (nonatomic, strong) UIButton *followButton;
@property (nonatomic, assign) BOOL followed;

@end

@implementation SpotifyAccountFollowingRowView

- (instancetype)initWithArtist:(SpotifyTrack *)artist followed:(BOOL)followed {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _artist = artist;
        _followed = followed;
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.layer.cornerRadius = 11.0;
    self.backgroundColor = [SpotifyTheme surface];

    SpotifyArtworkView *artworkView =
        [[SpotifyArtworkView alloc] initWithFrame:CGRectZero];
    artworkView.layer.cornerRadius = 23.0;
    [artworkView configureWithTrack:self.artist];
    [self addSubview:artworkView];

    UILabel *nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    nameLabel.text = self.artist.title;
    nameLabel.textColor = [SpotifyTheme primaryText];
    nameLabel.font = [SpotifyTheme fontOfSize:14.5 weight:UIFontWeightSemibold];
    [self addSubview:nameLabel];

    UILabel *genreLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    genreLabel.text = [NSString stringWithFormat:@"%@ · 艺人", self.artist.artist];
    genreLabel.textColor = [SpotifyTheme secondaryText];
    genreLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightRegular];
    [self addSubview:genreLabel];

    _followButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _followButton.layer.cornerRadius = 14.0;
    _followButton.titleLabel.font =
        [SpotifyTheme fontOfSize:11.0 weight:UIFontWeightBold];
    [_followButton addTarget:self
                      action:@selector(followTapped:)
            forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_followButton];
    [self updateFollowButton];

    [artworkView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self).offset(8.0);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(46.0);
    }];
    [_followButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self).offset(-9.0);
        make.centerY.equalTo(self);
        make.width.mas_equalTo(68.0);
        make.height.mas_equalTo(28.0);
    }];
    [nameLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(artworkView.mas_right).offset(10.0);
        make.right.lessThanOrEqualTo(_followButton.mas_left).offset(-8.0);
        make.top.equalTo(self).offset(9.0);
        make.height.mas_equalTo(19.0);
    }];
    [genreLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(nameLabel);
        make.right.lessThanOrEqualTo(_followButton.mas_left).offset(-8.0);
        make.top.equalTo(nameLabel.mas_bottom).offset(1.0);
        make.height.mas_equalTo(16.0);
    }];

    self.accessibilityLabel =
        [NSString stringWithFormat:@"%@，%@", self.artist.title, self.artist.artist];
    self.accessibilityTraits = UIAccessibilityTraitButton;
}

- (void)updateFollowButton {
    NSString *title = self.followed ? @"已关注" : @"关注";
    UIColor *color = self.followed ? [SpotifyTheme secondaryText]
                                   : [SpotifyTheme brandGreen];
    [self.followButton setTitle:title forState:UIControlStateNormal];
    [self.followButton setTitleColor:color forState:UIControlStateNormal];
    self.followButton.backgroundColor =
        self.followed ? [SpotifyTheme subtleSurface]
                      : [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.12];
    self.followButton.layer.borderWidth = self.followed ? 0.0 : 1.0;
    self.followButton.layer.borderColor =
        [[SpotifyTheme brandGreen] colorWithAlphaComponent:0.28].CGColor;
    self.followButton.accessibilityLabel =
        [NSString stringWithFormat:@"%@ %@",
         self.followed ? @"取消关注" : @"关注", self.artist.title];
}

- (void)followTapped:(id)sender {
    self.followed = !self.followed;
    [self updateFollowButton];
    UISelectionFeedbackGenerator *feedback =
        [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
    if (self.followToggledBlock) {
        self.followToggledBlock(self.artist);
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor =
        highlighted ? [SpotifyTheme elevatedSurface] : [SpotifyTheme surface];
}

@end
