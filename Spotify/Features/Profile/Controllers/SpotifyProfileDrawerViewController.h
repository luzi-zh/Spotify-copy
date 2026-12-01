//
//  SpotifyProfileDrawerViewController.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileDrawerViewController : UIViewController

@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *title);
@property (nonatomic, copy, nullable) void (^switchAccountBlock)(void);
@property (nonatomic, copy, nullable) void (^logoutBlock)(void);
@property (nonatomic, copy, nullable) void (^likedContentBlock)(void);
@property (nonatomic, copy, nullable) void (^playlistsBlock)(void);
@property (nonatomic, copy, nullable) void (^followingBlock)(void);

@end

NS_ASSUME_NONNULL_END
