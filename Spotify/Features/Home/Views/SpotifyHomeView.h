//
//  SpotifyHomeView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyHomeFeedModel;

@interface SpotifyHomeView : UIView

@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);
@property (nonatomic, copy, nullable) void (^profileSelectedBlock)(void);
@property (nonatomic, copy, nullable) void (^searchSelectedBlock)(void);
@property (nonatomic, copy, nullable) void (^searchKeywordSelectedBlock)(NSString *keyword);
@property (nonatomic, copy, nullable) void (^refreshRequestedBlock)(void);

- (void)updateGreeting;
- (void)updateAccountName:(NSString *)displayName isGuest:(BOOL)isGuest;
- (void)updateAccountName:(NSString *)displayName
                  isGuest:(BOOL)isGuest
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString;
- (void)updateRecentTracks:(NSArray<SpotifyTrack *> *)tracks;
- (void)applyFeedModel:(SpotifyHomeFeedModel *)feedModel;
- (void)endRefreshing;
- (void)playEntranceAnimation;

#if DEBUG
- (void)debugApplyFilterAtIndex:(NSInteger)index;
- (void)debugScrollMadeForYouShelfToEnd;
#endif

@end

NS_ASSUME_NONNULL_END
