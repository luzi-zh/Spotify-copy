//
//  SpotifyQueueView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyQueueView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^shuffleBlock)(void);
@property (nonatomic, copy, nullable) void (^trackSelectedBlock)(NSInteger queueIndex);

- (void)reloadWithTracks:(NSArray<SpotifyTrack *> *)tracks
            currentIndex:(NSInteger)currentIndex
                isPlaying:(BOOL)isPlaying
           shuffleEnabled:(BOOL)shuffleEnabled;

@end

NS_ASSUME_NONNULL_END
