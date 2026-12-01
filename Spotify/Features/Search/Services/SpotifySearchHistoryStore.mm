//
//  SpotifySearchHistoryStore.mm
//  Spotify
//

#import "SpotifySearchHistoryStore.h"
#import "SpotifyDatabaseManager+Internal.h"

NSNotificationName const SpotifySearchHistoryDidChangeNotification =
    @"SpotifySearchHistoryDidChangeNotification";

static NSString * const SpotifySearchHistoryTable = @"search_history";
static NSString * const SpotifySearchHistoryDefaultsKey = @"SpotifySearchHistory";
static const NSInteger SpotifySearchHistoryLimit = 6;

@interface SpotifySearchHistoryRecord : NSObject <WCTTableCoding>

@property (nonatomic, copy) NSString *normalizedQuery;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, assign) NSTimeInterval updatedAt;

WCDB_PROPERTY(normalizedQuery)
WCDB_PROPERTY(query)
WCDB_PROPERTY(updatedAt)

@end

@implementation SpotifySearchHistoryRecord

WCDB_IMPLEMENTATION(SpotifySearchHistoryRecord)
WCDB_SYNTHESIZE(normalizedQuery)
WCDB_SYNTHESIZE(query)
WCDB_SYNTHESIZE(updatedAt)

WCDB_PRIMARY(normalizedQuery)
WCDB_INDEX("_updatedAt_index", updatedAt)

@end

@interface SpotifySearchHistoryStore ()

@property (nonatomic, strong) WCTDatabase *database;
@property (nonatomic, strong) NSUserDefaults *defaults;
@property (nonatomic, strong) NSMutableArray<NSString *> *storedQueries;
@property (nonatomic, assign) NSTimeInterval maxUpdatedAt;

@end

@implementation SpotifySearchHistoryStore

+ (instancetype)sharedStore {
    static SpotifySearchHistoryStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[self alloc] init];
    });
    return store;
}

- (instancetype)init {
    return [self initWithDatabasePath:[SpotifyDatabaseManager defaultDatabasePath]
                         userDefaults:[NSUserDefaults standardUserDefaults]];
}

- (instancetype)initWithDatabasePath:(NSString *)databasePath
                        userDefaults:(nullable NSUserDefaults *)userDefaults {
    self = [super init];
    if (self) {
        _defaults = userDefaults ?: [NSUserDefaults standardUserDefaults];
        _database = [SpotifyDatabaseManager databaseAtPath:databasePath];
        [_database createTable:SpotifySearchHistoryTable
                     withClass:SpotifySearchHistoryRecord.class];
        _storedQueries = [NSMutableArray array];
        _maxUpdatedAt = 0.0;

        [self loadFromDatabase];
        [self migrateLegacyDefaultsIfNeeded];
    }
    return self;
}

- (NSArray<NSString *> *)queries {
    return [self.storedQueries copy];
}

- (void)addQuery:(NSString *)query {
    NSString *trimmed =
        [query stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return;
    }

    NSMutableArray<NSString *> *updated = [NSMutableArray array];
    for (NSString *saved in self.storedQueries) {
        if ([saved caseInsensitiveCompare:trimmed] != NSOrderedSame) {
            [updated addObject:saved];
        }
    }
    [updated insertObject:trimmed atIndex:0];

    NSMutableArray<NSString *> *evictedNormalized = [NSMutableArray array];
    while (updated.count > SpotifySearchHistoryLimit) {
        NSString *removed = updated.lastObject;
        if (removed.length > 0) {
            [evictedNormalized addObject:removed.lowercaseString];
        }
        [updated removeLastObject];
    }
    self.storedQueries = updated;

    NSTimeInterval updatedAt = [self nextMonotonicTimestamp];
    SpotifySearchHistoryRecord *record = [[SpotifySearchHistoryRecord alloc] init];
    record.normalizedQuery = trimmed.lowercaseString;
    record.query = trimmed;
    record.updatedAt = updatedAt;

    [self.database runTransaction:^BOOL(WCTHandle *handle) {
        if (![handle insertOrReplaceObject:record intoTable:SpotifySearchHistoryTable]) {
            return NO;
        }
        for (NSString *evicted in evictedNormalized) {
            [handle deleteFromTable:SpotifySearchHistoryTable
                              where:SpotifySearchHistoryRecord.normalizedQuery == evicted];
        }
        return YES;
    }];

    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifySearchHistoryDidChangeNotification
                      object:self];
}

- (void)clear {
    [self.storedQueries removeAllObjects];
    [self.database deleteFromTable:SpotifySearchHistoryTable];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:SpotifySearchHistoryDidChangeNotification
                      object:self];
}

#pragma mark - Private

- (NSTimeInterval)nextMonotonicTimestamp {
    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSTimeInterval next = now > self.maxUpdatedAt ? now : (self.maxUpdatedAt + 0.000001);
    self.maxUpdatedAt = next;
    return next;
}

- (void)loadFromDatabase {
    NSArray<SpotifySearchHistoryRecord *> *records =
        [self.database getObjectsOfClass:SpotifySearchHistoryRecord.class
                               fromTable:SpotifySearchHistoryTable
                                  orders:SpotifySearchHistoryRecord.updatedAt.asOrder(WCTOrderedDescending)
                                   limit:SpotifySearchHistoryLimit];
    for (SpotifySearchHistoryRecord *record in records) {
        if (record.query.length > 0) {
            [self.storedQueries addObject:record.query];
            if (record.updatedAt > self.maxUpdatedAt) {
                self.maxUpdatedAt = record.updatedAt;
            }
        }
    }
}

- (void)migrateLegacyDefaultsIfNeeded {
    NSArray *saved = [self.defaults arrayForKey:SpotifySearchHistoryDefaultsKey];
    if (![saved isKindOfClass:[NSArray class]] || saved.count == 0) {
        return;
    }

    NSTimeInterval baseTime = [[NSDate date] timeIntervalSince1970];
    NSMutableArray<SpotifySearchHistoryRecord *> *records = [NSMutableArray array];
    NSMutableSet<NSString *> *seenNormalized = [NSMutableSet set];
    for (NSString *existing in self.storedQueries) {
        [seenNormalized addObject:existing.lowercaseString];
    }

    for (NSUInteger index = 0; index < saved.count; index++) {
        id item = saved[index];
        if (![item isKindOfClass:[NSString class]] || [item length] == 0) {
            continue;
        }
        if ((NSInteger)self.storedQueries.count >= SpotifySearchHistoryLimit) {
            break;
        }
        NSString *normalized = [(NSString *)item lowercaseString];
        if ([seenNormalized containsObject:normalized]) {
            continue;
        }
        [seenNormalized addObject:normalized];
        [self.storedQueries addObject:item];

        NSTimeInterval updatedAt = baseTime - ((NSTimeInterval)index * 0.001);
        if (updatedAt > self.maxUpdatedAt) {
            self.maxUpdatedAt = updatedAt;
        }
        SpotifySearchHistoryRecord *record = [[SpotifySearchHistoryRecord alloc] init];
        record.normalizedQuery = normalized;
        record.query = item;
        record.updatedAt = updatedAt;
        [records addObject:record];
    }

    if (records.count > 0) {
        [self.database insertOrReplaceObjects:records intoTable:SpotifySearchHistoryTable];
    }
    [self.defaults removeObjectForKey:SpotifySearchHistoryDefaultsKey];
}

@end
