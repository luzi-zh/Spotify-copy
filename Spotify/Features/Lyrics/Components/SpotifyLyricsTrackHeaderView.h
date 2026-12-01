//
//  SpotifyLyricsTrackHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyricsTrackHeaderView : UIView

- (void)updateTrack:(SpotifyTrack *)track;
- (void)updateStatusText:(NSString *)statusText;

@end

NS_ASSUME_NONNULL_END
