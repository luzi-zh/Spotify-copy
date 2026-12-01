//
//  SpotifySearchResultsViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchResultsViewController : UIViewController

@property (nonatomic, copy, nullable) void (^dismissedBlock)(void);

- (instancetype)initWithQuery:(NSString *)query;

@end

NS_ASSUME_NONNULL_END
