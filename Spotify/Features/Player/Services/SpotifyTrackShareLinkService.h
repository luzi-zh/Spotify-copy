//
//  SpotifyTrackShareLinkService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyTrackShareLinkService : NSObject

+ (nullable NSURL *)shareURLForTrack:(SpotifyTrack *)track;
+ (BOOL)canShareTrack:(SpotifyTrack *)track;

@end

NS_ASSUME_NONNULL_END
