//
//  SpotifyAPITask.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAPITask : NSObject

@property (nonatomic, assign, readonly, getter=isCancelled) BOOL cancelled;

- (instancetype)initWithCancelHandler:(nullable dispatch_block_t)cancelHandler;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
