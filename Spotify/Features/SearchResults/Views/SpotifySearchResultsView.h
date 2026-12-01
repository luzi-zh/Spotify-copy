//
//  SpotifySearchResultsView.h
//  Spotify
//

#import <UIKit/UIKit.h>
#import "SpotifySearchResult.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchResultsView : UIView

@property (nonatomic, copy, nullable) void (^backBlock)(void);
@property (nonatomic, copy, nullable) void (^retryBlock)(void);
@property (nonatomic, copy, nullable) void (^resultSelectedBlock)(
    SpotifySearchResult *result);
@property (nonatomic, copy, nullable) void (^openPlayerBlock)(void);
@property (nonatomic, copy, nullable) void (^playToggledBlock)(void);
@property (nonatomic, copy, nullable) void (^likeToggledBlock)(void);

- (void)configureWithQuery:(NSString *)query
                   results:(NSArray<SpotifySearchResult *> *)results;
- (void)updatePlaybackWithTrack:(nullable SpotifyTrack *)track
                        isPlaying:(BOOL)isPlaying
                           liked:(BOOL)liked
                        progress:(CGFloat)progress;
- (void)updatePlaybackWithTrack:(nullable SpotifyTrack *)track
                        isPlaying:(BOOL)isPlaying
                           liked:(BOOL)liked
                    trialPreview:(BOOL)trialPreview
                        progress:(CGFloat)progress;
- (void)updatePlaybackProgress:(CGFloat)progress;
- (void)setLoading:(BOOL)loading;
- (void)showErrorWithTitle:(NSString *)title message:(NSString *)message;
- (void)showMessage:(NSString *)message;

@end

NS_ASSUME_NONNULL_END
