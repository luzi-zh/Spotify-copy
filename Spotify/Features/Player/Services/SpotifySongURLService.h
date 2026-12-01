//
//  SpotifySongURLService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const SpotifySongURLServiceErrorDomain;

typedef NS_ENUM(NSInteger, SpotifySongURLServiceErrorCode) {
    SpotifySongURLServiceErrorUnsupportedTrack = 1,
    SpotifySongURLServiceErrorUnavailable = 2,
    SpotifySongURLServiceErrorInvalidResponse = 3
};

typedef void (^SpotifySongURLServiceCompletion)(
    NSURL * _Nullable audioURL,
    NSError * _Nullable error);

@interface SpotifySongURLService : NSObject

@property (nonatomic, assign, readonly, getter=isLastResolvedTrialPreview) BOOL lastResolvedTrialPreview;
@property (nonatomic, assign, readonly) NSTimeInterval lastResolvedTrialDuration;

- (void)fetchPlaybackURLForTrack:(SpotifyTrack *)track
                      completion:(SpotifySongURLServiceCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
