//
//  SpotifyDatabaseManager.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyDatabaseManager : NSObject

+ (NSString *)defaultDatabasePath;
+ (NSString *)databasePathForUserDefaults:(nullable NSUserDefaults *)userDefaults
                                 scopeKey:(NSString *)scopeKey;

@end

NS_ASSUME_NONNULL_END
