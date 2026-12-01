//
//  SpotifyProfileMenuRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyProfileMenuItem.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileMenuRowView : UIControl

@property (nonatomic, copy, readonly) NSString *itemTitle;

- (instancetype)initWithItem:(SpotifyProfileMenuItem *)item;

@end

NS_ASSUME_NONNULL_END
