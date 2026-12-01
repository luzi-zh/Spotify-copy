//
//  SpotifySceneCardView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyHomeCategory.h"
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySceneCardView : UIControl

@property (nonatomic, strong, readonly, nullable) SpotifyTrack *track;
@property (nonatomic, strong, readonly, nullable) SpotifyHomeCategory *category;

- (instancetype)initWithCategory:(SpotifyHomeCategory *)category;
- (instancetype)initWithTrack:(SpotifyTrack *)track
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName;

@end

NS_ASSUME_NONNULL_END
