//
//  SpotifyEmptyStateView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyEmptyStateView : UIView

@property (nonatomic, copy, nullable) void (^actionBlock)(void);

- (instancetype)initWithSymbolName:(nullable NSString *)symbolName
                             title:(NSString *)title
                           message:(nullable NSString *)message
                       actionTitle:(nullable NSString *)actionTitle;

- (void)configureWithSymbolName:(nullable NSString *)symbolName
                          title:(NSString *)title
                        message:(nullable NSString *)message
                    actionTitle:(nullable NSString *)actionTitle;

@end

NS_ASSUME_NONNULL_END
