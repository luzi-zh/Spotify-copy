//
//  SpotifySearchResult.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SpotifySearchResultKind) {
    SpotifySearchResultKindTrack = 0,
    SpotifySearchResultKindCollection = 1
};

@interface SpotifySearchResult : NSObject

@property (nonatomic, strong, readonly) SpotifyTrack *track;
@property (nonatomic, assign, readonly) SpotifySearchResultKind kind;
@property (nonatomic, copy, readonly) NSString *typeTitle;

- (instancetype)initWithTrack:(SpotifyTrack *)track
                         kind:(SpotifySearchResultKind)kind
                    typeTitle:(NSString *)typeTitle;

@end

NS_ASSUME_NONNULL_END
