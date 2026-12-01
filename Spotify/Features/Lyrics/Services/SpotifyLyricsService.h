//
//  SpotifyLyricsService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@class SpotifyLyrics;

FOUNDATION_EXPORT NSString * const SpotifyLyricsServiceErrorDomain;

typedef NS_ENUM(NSInteger, SpotifyLyricsServiceErrorCode) {
    SpotifyLyricsServiceErrorUnsupportedTrack = 1,
    SpotifyLyricsServiceErrorEmptyResponse = 2
};

typedef void (^SpotifyLyricsServiceCompletion)(
    SpotifyLyrics * _Nullable lyrics,
    NSError * _Nullable error);

@interface SpotifyLyricsService : NSObject

- (void)fetchLyricsForTrack:(SpotifyTrack *)track
                 completion:(SpotifyLyricsServiceCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
