//
//  SpotifyPlaybackSystemCoordinator.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPlaybackSystemCoordinator : NSObject

+ (instancetype)sharedCoordinator;
- (void)start;

@end

NS_ASSUME_NONNULL_END
