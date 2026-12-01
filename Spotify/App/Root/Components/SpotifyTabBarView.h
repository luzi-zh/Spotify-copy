//
//  SpotifyTabBarView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyTabBarView : UIView

@property (nonatomic, assign, readonly) NSInteger selectedIndex;
@property (nonatomic, copy, nullable) void (^tabSelectedBlock)(NSInteger index);

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles
                 normalSymbols:(NSArray<NSString *> *)normalSymbols
               selectedSymbols:(NSArray<NSString *> *)selectedSymbols;
- (void)setSelectedIndex:(NSInteger)selectedIndex;

@end

NS_ASSUME_NONNULL_END
