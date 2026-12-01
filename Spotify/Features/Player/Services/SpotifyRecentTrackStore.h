//
//  SpotifyRecentTrackStore.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyRecentTrackStore : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyTrack *> *tracks;

- (instancetype)init;
- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults NS_DESIGNATED_INITIALIZER;

- (void)recordTrack:(SpotifyTrack *)track;

@end

NS_ASSUME_NONNULL_END
