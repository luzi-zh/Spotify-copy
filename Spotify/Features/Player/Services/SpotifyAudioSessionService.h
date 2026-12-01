//
//  SpotifyAudioSessionService.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class SpotifyPlaybackManager;

@interface SpotifyAudioSessionService : NSObject

- (instancetype)initWithPlaybackManager:(SpotifyPlaybackManager *)playbackManager;
- (void)start;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
