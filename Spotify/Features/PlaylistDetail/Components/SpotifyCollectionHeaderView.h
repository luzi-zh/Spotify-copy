//
//  SpotifyCollectionHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyCollectionHeaderView : UIStackView

@property (nonatomic, copy, nullable) void (^backBlock)(void);
@property (nonatomic, copy, nullable) void (^moreBlock)(void);
@property (nonatomic, copy, nullable) void (^playBlock)(void);
@property (nonatomic, copy, nullable) void (^shuffleBlock)(void);

- (instancetype)initWithCollection:(SpotifyTrack *)collection
                          trackCount:(NSInteger)trackCount;
- (void)updateTrackCount:(NSInteger)trackCount;
- (void)setPlaying:(BOOL)playing;

@end

NS_ASSUME_NONNULL_END
