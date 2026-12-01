//
//  SpotifyDatabaseManager.mm
//  Spotify
//

#import "SpotifyDatabaseManager+Internal.h"

@implementation SpotifyDatabaseManager

+ (NSString *)defaultDatabasePath {
    NSArray<NSURL *> *directories =
        [[NSFileManager defaultManager] URLsForDirectory:NSApplicationSupportDirectory
                                               inDomains:NSUserDomainMask];
    NSURL *baseURL = directories.firstObject
        ?: [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];
    NSURL *folderURL = [baseURL URLByAppendingPathComponent:@"Spotify" isDirectory:YES];
    [[NSFileManager defaultManager] createDirectoryAtURL:folderURL
                             withIntermediateDirectories:YES
                                              attributes:nil
                                                   error:nil];
    return [folderURL URLByAppendingPathComponent:@"spotify.db" isDirectory:NO].path;
}

+ (NSString *)databasePathForUserDefaults:(nullable NSUserDefaults *)userDefaults
                                 scopeKey:(NSString *)scopeKey {
    if (userDefaults == nil || userDefaults == [NSUserDefaults standardUserDefaults]) {
        return [self defaultDatabasePath];
    }
    NSString *existingPath = [userDefaults stringForKey:scopeKey];
    if (existingPath.length > 0) {
        return existingPath;
    }
    NSString *fileName =
        [NSString stringWithFormat:@"spotify-test-%@.db", NSUUID.UUID.UUIDString];
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:fileName];
    [userDefaults setObject:path forKey:scopeKey];
    return path;
}

+ (WCTDatabase *)databaseAtPath:(NSString *)path {
    NSString *resolvedPath = path.length > 0 ? path : [self defaultDatabasePath];
    NSString *standardizedPath = resolvedPath.stringByStandardizingPath;
    NSString *directory = [standardizedPath stringByDeletingLastPathComponent];
    if (directory.length > 0) {
        [[NSFileManager defaultManager] createDirectoryAtPath:directory
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];
    }

    if ([standardizedPath isEqualToString:[self defaultDatabasePath].stringByStandardizingPath]) {
        static WCTDatabase *sharedDatabase;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            sharedDatabase = [[WCTDatabase alloc] initWithPath:standardizedPath];
        });
        return sharedDatabase;
    }

    return [[WCTDatabase alloc] initWithPath:standardizedPath];
}

@end
