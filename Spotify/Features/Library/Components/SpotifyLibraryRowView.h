//
//  SpotifyLibraryRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLibraryRowView : UIControl

@property (nonatomic, strong, nullable) SpotifyTrack *track;

- (void)configureWithTrack:(SpotifyTrack *)track subtitle:(NSString *)subtitle;

@end

NS_ASSUME_NONNULL_END
