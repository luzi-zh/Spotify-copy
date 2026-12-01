//
//  SpotifySearchResultsHeaderView.h
//  Spotify
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchResultsHeaderView : UIView

@property (nonatomic, copy, nullable) void (^backBlock)(void);

- (instancetype)initWithQuery:(NSString *)query;
- (void)updateWithQuery:(NSString *)query;
- (void)updateResultCount:(NSInteger)resultCount;

@end

NS_ASSUME_NONNULL_END
