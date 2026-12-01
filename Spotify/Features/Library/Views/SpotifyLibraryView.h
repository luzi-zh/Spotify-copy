//
//  SpotifyLibraryView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyLibraryModel;

@interface SpotifyLibraryView : UIView

@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);
@property (nonatomic, copy, nullable) void (^createPlaylistBlock)(void);
@property (nonatomic, copy, nullable) void (^refreshRequestedBlock)(void);

- (void)applyLibraryModel:(SpotifyLibraryModel *)model;
- (void)updateConnectionStatus:(BOOL)connected;
- (void)endRefreshing;

@end

NS_ASSUME_NONNULL_END
