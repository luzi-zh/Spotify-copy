//
//  SpotifyArtworkView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyArtworkView : UIView

@property (nonatomic, assign) NSInteger paletteIndex;
@property (nonatomic, copy, nullable) NSString *mark;
@property (nonatomic, copy, nullable) NSString *caption;
@property (nonatomic, assign) BOOL showsCaption;

- (void)configureWithTrack:(SpotifyTrack *)track;
- (void)refreshPalette;

@end

NS_ASSUME_NONNULL_END
