//
//  SpotifyHomeHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeHeaderView : UIView

@property (nonatomic, copy, nullable) void (^profileSelectedBlock)(void);

- (void)updateGreeting;
- (void)updateDisplayName:(NSString *)displayName isGuest:(BOOL)isGuest;
- (void)updateDisplayName:(NSString *)displayName
                  isGuest:(BOOL)isGuest
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString;

@end

NS_ASSUME_NONNULL_END
