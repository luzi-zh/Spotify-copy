//
//  SpotifyProfileDrawerContentView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileDrawerContentView : UIView

@property (nonatomic, copy, nullable) void (^closeBlock)(void);
@property (nonatomic, copy, nullable) void (^avatarTappedBlock)(void);
@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *title);
@property (nonatomic, copy, nullable) void (^switchAccountBlock)(void);
@property (nonatomic, copy, nullable) void (^logoutBlock)(void);
@property (nonatomic, copy, nullable) void (^likedContentBlock)(void);
@property (nonatomic, copy, nullable) void (^playlistsBlock)(void);
@property (nonatomic, copy, nullable) void (^followingBlock)(void);

- (instancetype)initWithDisplayName:(NSString *)displayName
                            account:(nullable NSString *)account
                            isGuest:(BOOL)isGuest
                         likedCount:(NSInteger)likedCount
                      playlistCount:(NSInteger)playlistCount
                     followingCount:(NSInteger)followingCount;
- (void)playEntranceAnimation;
- (void)updateAvatarWithDisplayName:(nullable NSString *)displayName
                        avatarImage:(nullable UIImage *)avatarImage
                    avatarURLString:(nullable NSString *)avatarURLString;

@end

NS_ASSUME_NONNULL_END
