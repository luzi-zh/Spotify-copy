//
//  SpotifySearchViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifySearchView.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchViewController : UIViewController

@property (nonatomic, strong, readonly) SpotifySearchView *contentView;
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);
@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);

#if DEBUG
- (void)debugApplySearchQuery:(NSString *)query;
#endif

@end

NS_ASSUME_NONNULL_END
