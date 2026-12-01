//
//  SpotifyAccountFollowingRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountFollowingRowView : UIControl

@property (nonatomic, strong, readonly) SpotifyTrack *artist;
@property (nonatomic, copy, nullable) void (^followToggledBlock)(
    SpotifyTrack *artist);

- (instancetype)initWithArtist:(SpotifyTrack *)artist followed:(BOOL)followed;

@end

NS_ASSUME_NONNULL_END
