//
//  SpotifyAccountLibraryHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyAccountLibraryHeaderView : UIView

@property (nonatomic, copy, nullable) void (^backBlock)(void);
@property (nonatomic, copy, nullable) void (^createBlock)(void);

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                 showsCreate:(BOOL)showsCreate;
- (void)updateSubtitle:(NSString *)subtitle;

@end

NS_ASSUME_NONNULL_END
