//
//  SpotifyFilterPill.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyFilterPill : UIControl

@property (nonatomic, copy, readonly) NSString *title;

- (instancetype)initWithTitle:(NSString *)title;

@end

NS_ASSUME_NONNULL_END
