//
//  SpotifyDatabaseManager+Internal.h
//  Spotify
//

#import "SpotifyDatabaseManager.h"
#import <WCDB/WCDBObjc.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyDatabaseManager (Internal)

+ (WCTDatabase *)databaseAtPath:(NSString *)path;

@end

NS_ASSUME_NONNULL_END
