//
//  SpotifyAccountSettingRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyAccountSettingItem.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountSettingRowView : UIControl

@property (nonatomic, strong, readonly) SpotifyAccountSettingItem *item;
@property (nonatomic, copy, nullable) void (^selectionBlock)(
    SpotifyAccountSettingItem *item);
@property (nonatomic, copy, nullable) void (^toggleBlock)(
    SpotifyAccountSettingItem *item, BOOL on);

- (instancetype)initWithItem:(SpotifyAccountSettingItem *)item;

@end

NS_ASSUME_NONNULL_END
