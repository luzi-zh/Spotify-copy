//
//  SpotifyLocalAccountStore.mm
//  Spotify
//

#import "SpotifyLocalAccountStore.h"
#import "SpotifyDatabaseManager+Internal.h"
#import "SpotifyLocalAccount.h"
#import <CommonCrypto/CommonDigest.h>
#import <Security/Security.h>

static NSString * const SpotifyLocalAccountsTable = @"local_accounts";
static NSString * const SpotifyLocalAccountMetaTable = @"local_account_meta";
static NSString * const SpotifyLocalLastUsedPhoneMetaKey = @"last_used_phone";
static NSString * const SpotifyLocalRegisteredAccountsKey = @"SpotifyLocalRegisteredAccountsV1";
static NSString * const SpotifyLocalLastUsedPhoneKey = @"SpotifyLocalLastUsedPhoneV1";
static NSString * const SpotifyLocalAccountDBScopeKey = @"SpotifyLocalAccountStoreDBPath";
static NSString * const SpotifyLocalAccountStoreErrorDomain = @"SpotifyLocalAccountStoreErrorDomain";

@interface SpotifyLocalAccountRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *phone;
@property (nonatomic, copy) NSString *nickname;
@property (nonatomic, copy) NSString *passwordSalt;
@property (nonatomic, copy) NSString *passwordHash;
@property (nonatomic, assign) NSTimeInterval createdAt;
@property (nonatomic, assign) NSTimeInterval lastLoginAt;

WCDB_PROPERTY(phone)
WCDB_PROPERTY(nickname)
WCDB_PROPERTY(passwordSalt)
WCDB_PROPERTY(passwordHash)
WCDB_PROPERTY(createdAt)
WCDB_PROPERTY(lastLoginAt)

+ (instancetype)recordFromAccount:(SpotifyLocalAccount *)account;
- (SpotifyLocalAccount *)toAccount;

@end

@implementation SpotifyLocalAccountRecord

WCDB_IMPLEMENTATION(SpotifyLocalAccountRecord)
WCDB_SYNTHESIZE(phone)
WCDB_SYNTHESIZE(nickname)
WCDB_SYNTHESIZE(passwordSalt)
WCDB_SYNTHESIZE(passwordHash)
WCDB_SYNTHESIZE(createdAt)
WCDB_SYNTHESIZE(lastLoginAt)

WCDB_PRIMARY(phone)
WCDB_INDEX("_lastLoginAt_index", lastLoginAt)

+ (instancetype)recordFromAccount:(SpotifyLocalAccount *)account {
    SpotifyLocalAccountRecord *record = [[SpotifyLocalAccountRecord alloc] init];
    record.phone = account.phone ?: @"";
    record.nickname = account.nickname ?: @"";
    record.passwordSalt = account.passwordSalt ?: @"";
    record.passwordHash = account.passwordHash ?: @"";
    record.createdAt = account.createdAt;
    record.lastLoginAt = account.lastLoginAt;
    return record;
}

- (SpotifyLocalAccount *)toAccount {
    return [[SpotifyLocalAccount alloc] initWithPhone:self.phone ?: @""
                                             nickname:self.nickname ?: @""
                                         passwordSalt:self.passwordSalt ?: @""
                                         passwordHash:self.passwordHash ?: @""
                                            createdAt:self.createdAt
                                          lastLoginAt:self.lastLoginAt];
}

@end

@interface SpotifyLocalAccountMetaRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *metaKey;
@property (nonatomic, copy, nullable) NSString *metaValue;

WCDB_PROPERTY(metaKey)
WCDB_PROPERTY(metaValue)

@end

@implementation SpotifyLocalAccountMetaRecord

WCDB_IMPLEMENTATION(SpotifyLocalAccountMetaRecord)
WCDB_SYNTHESIZE(metaKey)
WCDB_SYNTHESIZE(metaValue)

WCDB_PRIMARY(metaKey)

@end

@interface SpotifyLocalAccountStore ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableArray<SpotifyLocalAccount *> *storedAccounts;
@property (nonatomic, copy, readwrite, nullable) NSString *lastUsedPhone;

@end

@implementation SpotifyLocalAccountStore

+ (instancetype)sharedStore {
    static SpotifyLocalAccountStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (instancetype)init {
    return [self initWithUserDefaults:[NSUserDefaults standardUserDefaults]];
}

- (instancetype)initWithUserDefaults:(NSUserDefaults *)userDefaults {
    self = [super init];
    if (self) {
        _defaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
        NSString *databasePath =
            [SpotifyDatabaseManager databasePathForUserDefaults:_defaults
                                                       scopeKey:SpotifyLocalAccountDBScopeKey];
        _database = [SpotifyDatabaseManager databaseAtPath:databasePath];
        [_database createTable:SpotifyLocalAccountsTable
                     withClass:SpotifyLocalAccountRecord.class];
        [_database createTable:SpotifyLocalAccountMetaTable
                     withClass:SpotifyLocalAccountMetaRecord.class];
        _storedAccounts = [NSMutableArray array];

        [self loadFromDatabase];
        [self migrateLegacyDefaultsIfNeeded];
    }
    return self;
}

- (NSArray<SpotifyLocalAccount *> *)accounts {
    return [self sortedAccounts:[self.storedAccounts copy]];
}

- (nullable SpotifyLocalAccount *)accountForPhone:(NSString *)phone {
    NSString *trimmed = [self trimmedString:phone];
    if (trimmed.length == 0) {
        return nil;
    }
    for (SpotifyLocalAccount *account in self.storedAccounts) {
        if ([account.phone isEqualToString:trimmed]) {
            return account;
        }
    }
    return nil;
}

- (BOOL)hasAccountForPhone:(NSString *)phone {
    return [self accountForPhone:phone] != nil;
}

- (nullable SpotifyLocalAccount *)registerAccountWithPhone:(NSString *)phone
                                                  nickname:(NSString *)nickname
                                                  password:(NSString *)password
                                                     error:(NSError * _Nullable * _Nullable)error {
    NSString *trimmedPhone = [self trimmedString:phone];
    NSString *trimmedNickname = [self trimmedString:nickname];
    NSString *safePassword = password ?: @"";

    if (trimmedPhone.length == 0) {
        if (error != NULL) {
            *error = [self errorWithMessage:@"请输入有效的手机号码"];
        }
        return nil;
    }
    if (trimmedNickname.length < 2) {
        if (error != NULL) {
            *error = [self errorWithMessage:@"昵称至少需要 2 个字符"];
        }
        return nil;
    }
    if (safePassword.length < 6) {
        if (error != NULL) {
            *error = [self errorWithMessage:@"密码至少需要 6 个字符"];
        }
        return nil;
    }
    if ([self hasAccountForPhone:trimmedPhone]) {
        if (error != NULL) {
            *error = [self errorWithMessage:@"该手机号已注册本地账号，请直接登录"];
        }
        return nil;
    }

    NSString *salt = [self generateRandomSaltHex];
    NSString *hash = [self sha256HexForPassword:safePassword salt:salt];
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    SpotifyLocalAccount *account =
        [[SpotifyLocalAccount alloc] initWithPhone:trimmedPhone
                                          nickname:trimmedNickname
                                      passwordSalt:salt
                                      passwordHash:hash
                                         createdAt:now
                                       lastLoginAt:now];

    [self.storedAccounts addObject:account];
    self.lastUsedPhone = trimmedPhone;
    [self persistAccount:account];
    [self persistLastUsedPhone:trimmedPhone];
    return account;
}

- (nullable SpotifyLocalAccount *)recordLoginForPhone:(NSString *)phone
                                                error:(NSError * _Nullable * _Nullable)error {
    NSString *trimmedPhone = [self trimmedString:phone];
    NSUInteger index = [self indexOfAccountWithPhone:trimmedPhone];
    if (index == NSNotFound) {
        if (error != NULL) {
            *error = [self errorWithMessage:@"该手机号尚未注册本地账号，请先切换到注册"];
        }
        return nil;
    }

    SpotifyLocalAccount *existing = self.storedAccounts[index];
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    SpotifyLocalAccount *updated =
        [[SpotifyLocalAccount alloc] initWithPhone:existing.phone
                                          nickname:existing.nickname
                                      passwordSalt:existing.passwordSalt
                                      passwordHash:existing.passwordHash
                                         createdAt:existing.createdAt
                                       lastLoginAt:now];
    self.storedAccounts[index] = updated;
    self.lastUsedPhone = trimmedPhone;
    [self persistAccount:updated];
    [self persistLastUsedPhone:trimmedPhone];
    return updated;
}

- (BOOL)verifyPassword:(NSString *)password forPhone:(NSString *)phone {
    SpotifyLocalAccount *account = [self accountForPhone:phone];
    if (!account || account.passwordSalt.length == 0 || account.passwordHash.length == 0) {
        return NO;
    }
    NSString *computedHash = [self sha256HexForPassword:(password ?: @"")
                                                   salt:account.passwordSalt];
    return [computedHash isEqualToString:account.passwordHash];
}

- (BOOL)updateNickname:(NSString *)nickname forPhone:(NSString *)phone {
    NSString *trimmedNickname = [self trimmedString:nickname];
    NSString *trimmedPhone = [self trimmedString:phone];
    if (trimmedNickname.length == 0 || trimmedPhone.length == 0) {
        return NO;
    }
    NSUInteger index = [self indexOfAccountWithPhone:trimmedPhone];
    if (index == NSNotFound) {
        return NO;
    }
    SpotifyLocalAccount *existing = self.storedAccounts[index];
    SpotifyLocalAccount *updated =
        [[SpotifyLocalAccount alloc] initWithPhone:existing.phone
                                          nickname:trimmedNickname
                                      passwordSalt:existing.passwordSalt
                                      passwordHash:existing.passwordHash
                                         createdAt:existing.createdAt
                                       lastLoginAt:existing.lastLoginAt];
    self.storedAccounts[index] = updated;
    [self persistAccount:updated];
    return YES;
}

- (BOOL)removeAccountForPhone:(NSString *)phone {
    NSString *trimmedPhone = [self trimmedString:phone];
    NSUInteger index = [self indexOfAccountWithPhone:trimmedPhone];
    if (index == NSNotFound) {
        return NO;
    }
    [self.storedAccounts removeObjectAtIndex:index];
    [self.database deleteFromTable:SpotifyLocalAccountsTable
                             where:SpotifyLocalAccountRecord.phone == trimmedPhone];
    if ([self.lastUsedPhone isEqualToString:trimmedPhone]) {
        self.lastUsedPhone = self.accounts.firstObject.phone;
        [self persistLastUsedPhone:self.lastUsedPhone];
    }
    return YES;
}

#pragma mark - Private Helpers

- (void)loadFromDatabase {
    NSArray<SpotifyLocalAccountRecord *> *records =
        [self.database getObjectsOfClass:SpotifyLocalAccountRecord.class
                               fromTable:SpotifyLocalAccountsTable
                                  orders:{
                                      SpotifyLocalAccountRecord.lastLoginAt.asOrder(WCTOrderedDescending),
                                      SpotifyLocalAccountRecord.createdAt.asOrder(WCTOrderedDescending),
                                      SpotifyLocalAccountRecord.phone.asOrder(WCTOrderedAscending)
                                  }];
    NSMutableSet<NSString *> *seenPhones = [NSMutableSet set];
    for (SpotifyLocalAccountRecord *record in records) {
        if (record.phone.length == 0 || record.nickname.length == 0 ||
            [seenPhones containsObject:record.phone]) {
            continue;
        }
        [seenPhones addObject:record.phone];
        [self.storedAccounts addObject:[record toAccount]];
    }

    SpotifyLocalAccountMetaRecord *meta =
        [self.database getObjectOfClass:SpotifyLocalAccountMetaRecord.class
                              fromTable:SpotifyLocalAccountMetaTable
                                  where:SpotifyLocalAccountMetaRecord.metaKey == SpotifyLocalLastUsedPhoneMetaKey];
    NSString *trimmedLastPhone = [self trimmedString:meta.metaValue];
    if (trimmedLastPhone.length > 0 && [seenPhones containsObject:trimmedLastPhone]) {
        _lastUsedPhone = trimmedLastPhone;
    } else {
        _lastUsedPhone = self.accounts.firstObject.phone;
    }
}

- (void)migrateLegacyDefaultsIfNeeded {
    NSArray<id> *rawAccounts =
        [self.defaults arrayForKey:SpotifyLocalRegisteredAccountsKey];
    NSString *savedLastPhone = [self.defaults stringForKey:SpotifyLocalLastUsedPhoneKey];
    if ((![rawAccounts isKindOfClass:[NSArray class]] || rawAccounts.count == 0) &&
        savedLastPhone.length == 0) {
        return;
    }

    NSMutableSet<NSString *> *seenPhones = [NSMutableSet set];
    for (SpotifyLocalAccount *existing in self.storedAccounts) {
        [seenPhones addObject:existing.phone];
    }

    NSMutableArray<SpotifyLocalAccountRecord *> *recordsToInsert = [NSMutableArray array];
    for (id item in rawAccounts) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        SpotifyLocalAccount *account = [SpotifyLocalAccount accountFromDictionary:item];
        if (account && ![seenPhones containsObject:account.phone]) {
            [seenPhones addObject:account.phone];
            [self.storedAccounts addObject:account];
            [recordsToInsert addObject:[SpotifyLocalAccountRecord recordFromAccount:account]];
        }
    }

    if (recordsToInsert.count > 0) {
        [self.database insertOrReplaceObjects:recordsToInsert
                                    intoTable:SpotifyLocalAccountsTable];
    }

    NSString *trimmedLastPhone = [self trimmedString:savedLastPhone];
    if (trimmedLastPhone.length > 0 && [seenPhones containsObject:trimmedLastPhone]) {
        self.lastUsedPhone = trimmedLastPhone;
        [self persistLastUsedPhone:trimmedLastPhone];
    } else if (self.lastUsedPhone.length == 0) {
        self.lastUsedPhone = self.accounts.firstObject.phone;
        if (self.lastUsedPhone.length > 0) {
            [self persistLastUsedPhone:self.lastUsedPhone];
        }
    }

    [self.defaults removeObjectForKey:SpotifyLocalRegisteredAccountsKey];
    [self.defaults removeObjectForKey:SpotifyLocalLastUsedPhoneKey];
}

- (void)persistAccount:(SpotifyLocalAccount *)account {
    SpotifyLocalAccountRecord *record = [SpotifyLocalAccountRecord recordFromAccount:account];
    [self.database insertOrReplaceObject:record intoTable:SpotifyLocalAccountsTable];
}

- (void)persistLastUsedPhone:(nullable NSString *)phone {
    if (phone.length > 0) {
        SpotifyLocalAccountMetaRecord *meta = [[SpotifyLocalAccountMetaRecord alloc] init];
        meta.metaKey = SpotifyLocalLastUsedPhoneMetaKey;
        meta.metaValue = phone;
        [self.database insertOrReplaceObject:meta intoTable:SpotifyLocalAccountMetaTable];
    } else {
        [self.database deleteFromTable:SpotifyLocalAccountMetaTable
                                 where:SpotifyLocalAccountMetaRecord.metaKey == SpotifyLocalLastUsedPhoneMetaKey];
    }
}

- (NSArray<SpotifyLocalAccount *> *)sortedAccounts:(NSArray<SpotifyLocalAccount *> *)accounts {
    return [accounts sortedArrayUsingComparator:^NSComparisonResult(SpotifyLocalAccount *a,
                                                                    SpotifyLocalAccount *b) {
        if (a.lastLoginAt > b.lastLoginAt) {
            return NSOrderedAscending;
        }
        if (a.lastLoginAt < b.lastLoginAt) {
            return NSOrderedDescending;
        }
        if (a.createdAt > b.createdAt) {
            return NSOrderedAscending;
        }
        if (a.createdAt < b.createdAt) {
            return NSOrderedDescending;
        }
        return [a.phone compare:b.phone];
    }];
}

- (NSUInteger)indexOfAccountWithPhone:(NSString *)trimmedPhone {
    if (trimmedPhone.length == 0) {
        return NSNotFound;
    }
    for (NSUInteger idx = 0; idx < self.storedAccounts.count; idx++) {
        if ([self.storedAccounts[idx].phone isEqualToString:trimmedPhone]) {
            return idx;
        }
    }
    return NSNotFound;
}

- (NSString *)trimmedString:(nullable NSString *)value {
    return [(value ?: @"") stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)generateRandomSaltHex {
    uint8_t bytes[16];
    int status = SecRandomCopyBytes(kSecRandomDefault, sizeof(bytes), bytes);
    if (status == errSecSuccess) {
        return [self hexStringFromBytes:bytes length:sizeof(bytes)];
    }
    NSData *fallbackData = [NSUUID.UUID.UUIDString dataUsingEncoding:NSUTF8StringEncoding];
    return [self hexStringFromBytes:(const uint8_t *)fallbackData.bytes
                             length:fallbackData.length];
}

- (NSString *)sha256HexForPassword:(NSString *)password salt:(NSString *)salt {
    NSString *salted = [NSString stringWithFormat:@"%@:%@", salt ?: @"", password ?: @""];
    NSData *data = [salted dataUsingEncoding:NSUTF8StringEncoding];
    uint8_t digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    return [self hexStringFromBytes:digest length:CC_SHA256_DIGEST_LENGTH];
}

- (NSString *)hexStringFromBytes:(const uint8_t *)bytes length:(NSUInteger)length {
    NSMutableString *hex = [NSMutableString stringWithCapacity:length * 2];
    for (NSUInteger i = 0; i < length; i++) {
        [hex appendFormat:@"%02x", bytes[i]];
    }
    return [hex copy];
}

- (NSError *)errorWithMessage:(NSString *)message {
    return [NSError errorWithDomain:SpotifyLocalAccountStoreErrorDomain
                               code:-1
                           userInfo:@{NSLocalizedDescriptionKey : message ?: @"本地账号操作失败"}];
}

@end
