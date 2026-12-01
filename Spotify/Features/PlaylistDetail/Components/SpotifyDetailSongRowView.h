//
//  SpotifyDetailSongRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyDetailSongRowView : UIControl

@property (nonatomic, strong, readonly) SpotifyTrack *track;

- (instancetype)initWithTrack:(SpotifyTrack *)track index:(NSInteger)index;
- (void)setCurrent:(BOOL)current;

@end

NS_ASSUME_NONNULL_END
