//
//  SpotifyAudioEngine.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyAudioEngineProtocol.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAudioEngine : NSObject <SpotifyAudioEngineProtocol>

- (instancetype)init;

@end

NS_ASSUME_NONNULL_END
