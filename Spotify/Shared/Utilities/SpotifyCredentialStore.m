//
//  SpotifyCredentialStore.m
//  Spotify
//

#import "SpotifyCredentialStore.h"
#import <Security/Security.h>

static NSString * const SpotifyCredentialService =
    @"com.luzi.spotify.netease-session";
static NSString * const SpotifyCredentialAccount = @"session-cookie";

@implementation SpotifyCredentialStore

+ (instancetype)sharedStore {
    static SpotifyCredentialStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (NSMutableDictionary<id, id> *)baseQuery {
    return [@{
        (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService : SpotifyCredentialService,
        (__bridge id)kSecAttrAccount : SpotifyCredentialAccount
    } mutableCopy];
}

- (NSString *)sessionCookie {
    NSMutableDictionary<id, id> *query = [self baseQuery];
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status != errSecSuccess || result == NULL) {
        return nil;
    }
    NSData *data = (__bridge_transfer NSData *)result;
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

- (BOOL)saveSessionCookie:(NSString *)sessionCookie {
    NSMutableDictionary<id, id> *query = [self baseQuery];
    if (sessionCookie.length == 0) {
        OSStatus status = SecItemDelete((__bridge CFDictionaryRef)query);
        return status == errSecSuccess || status == errSecItemNotFound;
    }

    NSData *data = [sessionCookie dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary<id, id> *attributes = @{
        (__bridge id)kSecValueData : data,
        (__bridge id)kSecAttrAccessible :
            (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
    };
    OSStatus updateStatus =
        SecItemUpdate((__bridge CFDictionaryRef)query,
                      (__bridge CFDictionaryRef)attributes);
    if (updateStatus == errSecSuccess) {
        return YES;
    }
    if (updateStatus != errSecItemNotFound) {
        return NO;
    }

    NSMutableDictionary<id, id> *insertQuery = [self baseQuery];
    [insertQuery addEntriesFromDictionary:attributes];
    return SecItemAdd((__bridge CFDictionaryRef)insertQuery, NULL) == errSecSuccess;
}

@end
