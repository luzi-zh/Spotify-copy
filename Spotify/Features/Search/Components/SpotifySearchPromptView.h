//
//  SpotifySearchPromptView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchPromptView : UIControl

- (void)updateWithQuery:(NSString *)query;

@end

NS_ASSUME_NONNULL_END
