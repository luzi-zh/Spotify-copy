//
//  SpotifyShelfView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyShelfView : UIView

@property (nonatomic, copy, nullable) void (^seeAllBlock)(void);
@property (nonatomic, copy, nullable) void (^trackSelectedBlock)(SpotifyTrack *track);

- (instancetype)initWithTitle:(NSString *)title tracks:(NSArray<SpotifyTrack *> *)tracks;
- (void)configureEmptyStateWithSymbolName:(nullable NSString *)symbolName
                                    title:(NSString *)title
                                  message:(nullable NSString *)message;
- (void)updateTracks:(NSArray<SpotifyTrack *> *)tracks;

#if DEBUG
- (void)debugScrollToEnd;
#endif

@end

NS_ASSUME_NONNULL_END
