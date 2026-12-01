//
//  SpotifyCategoryTile.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyCategoryTile : UIControl

@property (nonatomic, copy, readonly) NSString *categoryTitle;

- (instancetype)initWithTitle:(NSString *)title
                   background:(UIColor *)background
                 paletteIndex:(NSInteger)paletteIndex;

@end

NS_ASSUME_NONNULL_END
