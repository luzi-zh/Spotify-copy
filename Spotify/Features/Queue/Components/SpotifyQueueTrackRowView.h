//
//  SpotifyQueueTrackRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyQueueTrackRowView : UIControl

@property (nonatomic, strong, readonly) SpotifyTrack *track;
@property (nonatomic, assign, readonly) NSInteger queueIndex;

- (instancetype)initWithTrack:(SpotifyTrack *)track index:(NSInteger)index;
- (void)setCurrent:(BOOL)current playing:(BOOL)playing;

@end

NS_ASSUME_NONNULL_END
