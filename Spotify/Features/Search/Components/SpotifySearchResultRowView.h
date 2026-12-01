//
//  SpotifySearchResultRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifySearchResult.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchResultRowView : UIControl

@property (nonatomic, strong, readonly) SpotifySearchResult *result;

- (instancetype)initWithResult:(SpotifySearchResult *)result;

@end

NS_ASSUME_NONNULL_END
