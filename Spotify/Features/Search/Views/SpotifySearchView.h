//
//  SpotifySearchView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifySearchSuggestion;

@interface SpotifySearchView : UIView

@property (nonatomic, copy, nullable) void (^actionBlock)(NSString *message);
@property (nonatomic, copy, nullable) void (^collectionSelectedBlock)(SpotifyTrack *collection);
@property (nonatomic, copy, nullable) void (^searchSubmittedBlock)(NSString *query);
@property (nonatomic, copy, nullable) void (^searchQueryChangedBlock)(NSString *query);

- (void)focusSearchField;
- (void)resetSearchField;
- (void)updateHotSearches:(NSArray<SpotifySearchSuggestion *> *)hotSearches;
- (void)updateSuggestions:(NSArray<SpotifySearchSuggestion *> *)suggestions;

#if DEBUG
- (void)debugApplySearchQuery:(NSString *)query;
#endif

@end

NS_ASSUME_NONNULL_END
