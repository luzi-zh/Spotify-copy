//
//  SpotifyAvatarView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAvatarView : UIView

@property (nonatomic, assign) BOOL showsEditBadge;

- (void)configureWithDisplayName:(nullable NSString *)displayName
                     avatarImage:(nullable UIImage *)avatarImage
                 avatarURLString:(nullable NSString *)avatarURLString;

@end

NS_ASSUME_NONNULL_END
