//
//  SpotifyTabBarView.m
//  Spotify
//

#import "SpotifyTabBarView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyTabItemView : UIControl

@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, copy) NSString *normalSymbol;
@property (nonatomic, copy) NSString *selectedSymbol;

- (instancetype)initWithTitle:(NSString *)title
                 normalSymbol:(NSString *)normalSymbol
               selectedSymbol:(NSString *)selectedSymbol;

@end

@implementation SpotifyTabItemView

- (instancetype)initWithTitle:(NSString *)title
                 normalSymbol:(NSString *)normalSymbol
               selectedSymbol:(NSString *)selectedSymbol {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _normalSymbol = [normalSymbol copy];
        _selectedSymbol = [selectedSymbol copy];

        _iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.userInteractionEnabled = NO;
        [self addSubview:_iconView];

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.text = title;
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.font = [SpotifyTheme fontOfSize:10.5 weight:UIFontWeightMedium];
        _titleLabel.userInteractionEnabled = NO;
        [self addSubview:_titleLabel];

        [_iconView mas_makeConstraints:^(MASConstraintMaker *make) {
            make.centerX.equalTo(self);
            make.top.equalTo(self).offset(8.0);
            make.width.height.mas_equalTo(22.0);
        }];
        [_titleLabel mas_makeConstraints:^(MASConstraintMaker *make) {
            make.top.equalTo(_iconView.mas_bottom).offset(3.0);
            make.left.right.equalTo(self);
            make.height.mas_equalTo(14.0);
        }];
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = title;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        [self updateAppearance];
    }
    return self;
}

- (void)setSelected:(BOOL)selected {
    BOOL becameSelected = (!self.isSelected && selected);
    [super setSelected:selected];
    self.accessibilityTraits = selected
        ? (UIAccessibilityTraitButton | UIAccessibilityTraitSelected)
        : UIAccessibilityTraitButton;
    [self updateAppearance];
    if (becameSelected && self.window != nil) {
        self.iconView.transform = CGAffineTransformMakeScale(1.08, 1.08);
        [UIView animateWithDuration:0.26
                              delay:0.0
             usingSpringWithDamping:0.65
              initialSpringVelocity:0.5
                            options:UIViewAnimationOptionBeginFromCurrentState |
                                    UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            self.iconView.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.65 : 1.0;
}

- (void)updateAppearance {
    UIColor *color = self.isSelected ? [SpotifyTheme primaryText] : [SpotifyTheme secondaryText];
    self.iconView.tintColor = color;
    self.titleLabel.textColor = color;
    self.titleLabel.font = [SpotifyTheme fontOfSize:10.5
                                         weight:self.isSelected ? UIFontWeightBold : UIFontWeightMedium];
    NSString *symbol = self.isSelected ? self.selectedSymbol : self.normalSymbol;
    self.iconView.image = [SpotifyTheme symbolNamed:symbol
                                              size:20.0
                                            weight:self.isSelected
                ? UIImageSymbolWeightSemibold
                : UIImageSymbolWeightRegular];
}

@end

@interface SpotifyTabBarView ()

@property (nonatomic, assign, readwrite) NSInteger selectedIndex;
@property (nonatomic, strong) NSArray<SpotifyTabItemView *> *tabItems;

@end

@implementation SpotifyTabBarView

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles
                 normalSymbols:(NSArray<NSString *> *)normalSymbols
               selectedSymbols:(NSArray<NSString *> *)selectedSymbols {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = [SpotifyTheme background];
        UIView *topBorder = [[UIView alloc] initWithFrame:CGRectZero];
        topBorder.backgroundColor = [SpotifyTheme separator];
        [self addSubview:topBorder];

        NSMutableArray<SpotifyTabItemView *> *items = [NSMutableArray array];
        for (NSInteger index = 0; index < titles.count; index++) {
            SpotifyTabItemView *item =
                [[SpotifyTabItemView alloc] initWithTitle:titles[index]
                                             normalSymbol:normalSymbols[index]
                                           selectedSymbol:selectedSymbols[index]];
            item.tag = index;
            [item addTarget:self
                     action:@selector(tabTapped:)
           forControlEvents:UIControlEventTouchUpInside];
            [items addObject:item];
        }
        self.tabItems = items;

        UIStackView *tabsStack = [[UIStackView alloc] initWithArrangedSubviews:items];
        tabsStack.axis = UILayoutConstraintAxisHorizontal;
        tabsStack.distribution = UIStackViewDistributionFillEqually;
        tabsStack.alignment = UIStackViewAlignmentFill;
        [self addSubview:tabsStack];

        [topBorder mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.top.equalTo(self);
            make.height.mas_equalTo(0.5);
        }];
        [tabsStack mas_makeConstraints:^(MASConstraintMaker *make) {
            make.left.right.top.equalTo(self);
            make.height.mas_equalTo(57.0);
        }];
        [self setSelectedIndex:0];
    }
    return self;
}

- (void)setSelectedIndex:(NSInteger)selectedIndex {
    _selectedIndex = selectedIndex;
    for (NSInteger index = 0; index < self.tabItems.count; index++) {
        self.tabItems[index].selected = index == selectedIndex;
    }
}

- (void)tabTapped:(SpotifyTabItemView *)sender {
    if (sender.tag == self.selectedIndex) {
        return;
    }
    UISelectionFeedbackGenerator *feedback = [UISelectionFeedbackGenerator new];
    [feedback selectionChanged];
    if (self.tabSelectedBlock) {
        self.tabSelectedBlock(sender.tag);
    }
}

@end
