//
//  SpotifyProfileAccountCardView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileAccountCardView : UIStackView

@property (nonatomic, copy, nullable) void (^avatarTappedBlock)(void);
@property (nonatomic, copy, nullable) void (^upgradeBlock)(void);
@property (nonatomic, copy, nullable) void (^likesBlock)(void);
@property (nonatomic, copy, nullable) void (^playlistsBlock)(void);
@property (nonatomic, copy, nullable) void (^followingBlock)(void);

- (instancetype)initWithDisplayName:(NSString *)displayName
                            account:(nullable NSString *)account
                            isGuest:(BOOL)isGuest
                         likedCount:(NSInteger)likedCount
                      playlistCount:(NSInteger)playlistCount
                     followingCount:(NSInteger)followingCount;

- (void)updateDisplayName:(NSString *)displayName
              avatarImage:(nullable UIImage *)avatarImage
          avatarURLString:(nullable NSString *)avatarURLString;

@end

NS_ASSUME_NONNULL_END
