//
//  SpotifySectionHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySectionHeaderView : UIView

@property (nonatomic, copy, nullable) void (^seeAllBlock)(void);

- (instancetype)initWithTitle:(NSString *)title showsSeeAll:(BOOL)showsSeeAll;

@end

NS_ASSUME_NONNULL_END
