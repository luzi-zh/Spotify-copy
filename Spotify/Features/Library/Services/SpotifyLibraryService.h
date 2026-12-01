//
//  SpotifyLibraryService.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyPage.h"

@class SpotifyLibraryModel;
@class SpotifyTrack;

NS_ASSUME_NONNULL_BEGIN

typedef void (^SpotifyLibraryServiceCompletion)(
    SpotifyLibraryModel * _Nullable model,
    NSError * _Nullable error);

typedef void (^SpotifyLibraryPageCompletion)(
    SpotifyPage<SpotifyTrack *> * _Nullable page,
    NSError * _Nullable error);

@interface SpotifyLibraryService : NSObject

- (void)fetchLibraryWithCompletion:(SpotifyLibraryServiceCompletion)completion;
- (void)fetchLibraryBypassingCache:(BOOL)bypassCache
                        completion:(SpotifyLibraryServiceCompletion)completion;
- (void)fetchPlaylistsWithOffset:(NSInteger)offset
                           limit:(NSInteger)limit
                     bypassCache:(BOOL)bypassCache
                      completion:(SpotifyLibraryPageCompletion)completion;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
