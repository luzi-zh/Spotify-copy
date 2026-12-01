//
//  SpotifyNowPlayingMetadataView.m
//  Spotify
//

#import "SpotifyNowPlayingMetadataView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyTrialBadgeLabel : UILabel
@end

@implementation SpotifyTrialBadgeLabel

- (void)drawTextInRect:(CGRect)rect {
    [super drawTextInRect:UIEdgeInsetsInsetRect(rect, UIEdgeInsetsMake(2.0, 6.0, 2.0, 6.0))];
}

- (CGSize)intrinsicContentSize {
    CGSize size = [super intrinsicContentSize];
    return CGSizeMake(size.width + 12.0, size.height + 4.0);
}

@end

@interface SpotifyNowPlayingMetadataView ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) SpotifyTrialBadgeLabel *trialBadgeLabel;
@property (nonatomic, strong) UIStackView *subtitleStack;
@property (nonatomic, strong) UIButton *likeButton;
@property (nonatomic, assign) BOOL liked;

@end

@implementation SpotifyNowPlayingMetadataView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.textColor = [SpotifyTheme primaryText];
    _titleLabel.font = [SpotifyTheme fontOfSize:24.0 weight:UIFontWeightHeavy];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _trialBadgeLabel = [[SpotifyTrialBadgeLabel alloc] initWithFrame:CGRectZero];
    _trialBadgeLabel.textColor = [SpotifyTheme colorWithHex:0xF5C451 alpha:1.0];
    _trialBadgeLabel.backgroundColor = [SpotifyTheme colorWithHex:0xF5C451 alpha:0.16];
    _trialBadgeLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightSemibold];
    _trialBadgeLabel.layer.cornerRadius = 4.0;
    _trialBadgeLabel.clipsToBounds = YES;
    _trialBadgeLabel.hidden = YES;
    [_trialBadgeLabel setContentHuggingPriority:UILayoutPriorityRequired
                                        forAxis:UILayoutConstraintAxisHorizontal];
    [_trialBadgeLabel setContentCompressionResistancePriority:UILayoutPriorityRequired
                                                      forAxis:UILayoutConstraintAxisHorizontal];

    _artistLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _artistLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.76];
    _artistLabel.font = [SpotifyTheme fontOfSize:15.0 weight:UIFontWeightMedium];
    _artistLabel.numberOfLines = 1;

    _subtitleStack = [[UIStackView alloc] initWithArrangedSubviews:@[
        _trialBadgeLabel, _artistLabel
    ]];
    _subtitleStack.axis = UILayoutConstraintAxisHorizontal;
    _subtitleStack.alignment = UIStackViewAlignmentCenter;
    _subtitleStack.spacing = 6.0;
    [self addSubview:_subtitleStack];

    _likeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_likeButton addTarget:self
                    action:@selector(likeTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_likeButton];

    [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.top.equalTo(self);
        make.right.lessThanOrEqualTo(_likeButton.mas_left).offset(-10.0);
        make.height.mas_equalTo(32.0);
    }];
    [_subtitleStack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(self);
        make.right.lessThanOrEqualTo(_likeButton.mas_left).offset(-10.0);
        make.top.equalTo(_titleLabel.mas_bottom).offset(4.0);
        make.height.mas_equalTo(22.0);
    }];
    [_likeButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(self);
        make.centerY.equalTo(self);
        make.width.height.mas_equalTo(42.0);
    }];
}

- (void)updateTrack:(SpotifyTrack *)track {
    self.titleLabel.text = track.title;
    self.artistLabel.text = track.artist;
}

- (void)updateTrialPreview:(BOOL)isTrial duration:(NSTimeInterval)duration {
    if (!isTrial) {
        self.trialBadgeLabel.hidden = YES;
        self.trialBadgeLabel.text = nil;
        return;
    }
    NSInteger seconds = (NSInteger)llround(duration);
    self.trialBadgeLabel.text = seconds >= 1
        ? [NSString stringWithFormat:@"试听 %lds", (long)seconds]
        : @"VIP 试听";
    self.trialBadgeLabel.hidden = NO;
}

- (void)updateLiked:(BOOL)liked {
    BOOL becameLiked = (!self.liked && liked);
    self.liked = liked;
    NSString *symbol = liked ? @"heart.fill" : @"heart";
    [self.likeButton setImage:[SpotifyTheme symbolNamed:symbol
                                                    size:20.0
                                                  weight:UIImageSymbolWeightSemibold]
                     forState:UIControlStateNormal];
    self.likeButton.tintColor = liked ? [SpotifyTheme brandGreen] : [SpotifyTheme primaryText];
    self.likeButton.accessibilityLabel = liked ? @"从喜欢的音乐中移除" : @"添加到喜欢的音乐";
    if (becameLiked) {
        self.likeButton.transform = CGAffineTransformMakeScale(1.24, 1.24);
        [UIView animateWithDuration:0.32
                              delay:0.0
             usingSpringWithDamping:0.55
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            self.likeButton.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)likeTapped:(id)sender {
    if (self.likeBlock) self.likeBlock();
}

@end
