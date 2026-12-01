//
//  SpotifySearchHistoryStore.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSNotificationName const SpotifySearchHistoryDidChangeNotification;

@interface SpotifySearchHistoryStore : NSObject

@property (nonatomic, copy, readonly) NSArray<NSString *> *queries;

+ (instancetype)sharedStore;

- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults;

- (void)addQuery:(NSString *)query;
- (void)clear;

@end

NS_ASSUME_NONNULL_END
