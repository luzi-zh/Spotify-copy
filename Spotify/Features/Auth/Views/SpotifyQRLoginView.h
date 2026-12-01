//
//  SpotifyQRLoginView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyQRLoginView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^retryBlock)(void);

- (void)setQRCodeImageData:(nullable NSData *)imageData;
- (void)setStatusText:(NSString *)statusText;
- (void)setLoading:(BOOL)loading;
- (void)showRetryButton:(BOOL)showRetryButton;

@end

NS_ASSUME_NONNULL_END
