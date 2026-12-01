//
//  SpotifyLaunchConfiguration.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLaunchConfiguration : NSObject

+ (NSInteger)initialTabIndex;
+ (NSInteger)homeFilterIndex;
+ (BOOL)shouldAutoplay;
+ (BOOL)shouldPresentProfileDrawer;
+ (NSString *)apiBaseURLString;

#if DEBUG
+ (nullable NSString *)debugSearchQuery;
+ (BOOL)shouldPresentQueue;
+ (BOOL)shouldPresentLyrics;
+ (nullable NSString *)debugAccountDestination;
#endif

+ (void)handleDebugPresentationWithScrollBlock:(void (^)(void))scrollBlock
                                openPlayerBlock:(void (^)(void))openPlayerBlock
                                openDetailBlock:(void (^)(void))openDetailBlock;

@end

NS_ASSUME_NONNULL_END
