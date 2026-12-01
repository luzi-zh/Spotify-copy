//
//  SpotifyHomeViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyHomeView.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeViewController : UIViewController

@property (nonatomic, strong, readonly) SpotifyHomeView *contentView;
@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);
@property (nonatomic, copy, nullable) void (^profileSelectedBlock)(void);
@property (nonatomic, copy, nullable) void (^searchSelectedBlock)(void);
@property (nonatomic, copy, nullable) void (^searchKeywordSelectedBlock)(NSString *keyword);

- (void)updateGreeting;
- (void)playEntranceAnimationIfNeeded;

#if DEBUG
- (void)debugApplyFilterAtIndex:(NSInteger)index;
- (void)debugScrollMadeForYouShelfToEnd;
#endif

@end

NS_ASSUME_NONNULL_END
