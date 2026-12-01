//
//  SpotifySearchResultsFilterBar.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchResultsFilterBar : UIView

@property (nonatomic, assign, readonly) NSInteger selectedIndex;
@property (nonatomic, copy, nullable) void (^filterSelectedBlock)(NSInteger index);

- (void)selectFilterAtIndex:(NSInteger)index;

@end

NS_ASSUME_NONNULL_END
