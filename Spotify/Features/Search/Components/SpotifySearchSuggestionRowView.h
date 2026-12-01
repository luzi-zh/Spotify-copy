//
//  SpotifySearchSuggestionRowView.h
//  Spotify
//

#import <UIKit/UIKit.h>

@class SpotifySearchSuggestion;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchSuggestionRowView : UIControl

@property (nonatomic, strong, readonly) SpotifySearchSuggestion *suggestion;

- (instancetype)initWithSuggestion:(SpotifySearchSuggestion *)suggestion
                         showsRank:(BOOL)showsRank;

@end

NS_ASSUME_NONNULL_END
