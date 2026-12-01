//
//  SpotifyJSON.m
//  Spotify
//

#import "SpotifyJSON.h"

@implementation SpotifyJSON

+ (nullable NSDictionary<NSString *, id> *)dictionaryFromObject:(nullable id)object {
    if ([object isKindOfClass:[NSDictionary class]]) {
        return object;
    }
    return nil;
}

+ (nullable NSDictionary<NSString *, id> *)dictionaryForKey:(NSString *)key
                                               inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || key.length == 0) {
        return nil;
    }
    return [self dictionaryFromObject:dictionary[key]];
}

+ (NSArray<id> *)arrayForKey:(NSString *)key
                inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || key.length == 0) {
        return @[];
    }
    id value = dictionary[key];
    return [value isKindOfClass:[NSArray class]] ? value : @[];
}

+ (NSArray<NSDictionary<NSString *, id> *> *)dictionaryArrayForKey:(NSString *)key
                                                      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    return [self dictionaryArrayFromObject:[self arrayForKey:key inDictionary:dictionary]];
}

+ (NSArray<NSDictionary<NSString *, id> *> *)dictionaryArrayFromObject:(nullable id)object {
    if (![object isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSArray *raw = (NSArray *)object;
    NSMutableArray<NSDictionary<NSString *, id> *> *result =
        [NSMutableArray arrayWithCapacity:raw.count];
    for (id element in raw) {
        if ([element isKindOfClass:[NSDictionary class]]) {
            [result addObject:element];
        }
    }
    return [result copy];
}

+ (nullable NSString *)stringForKey:(NSString *)key
                       inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || key.length == 0) {
        return nil;
    }
    id value = dictionary[key];
    if ([value isKindOfClass:[NSString class]]) {
        return value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return nil;
}

+ (NSString *)nonEmptyStringForKey:(NSString *)key
                      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
                          fallback:(NSString *)fallback {
    NSString *value = [self stringForKey:key inDictionary:dictionary];
    NSString *trimmed = [value stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return trimmed.length > 0 ? trimmed : fallback;
}

+ (nullable NSNumber *)numberForKey:(NSString *)key
                       inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]] || key.length == 0) {
        return nil;
    }
    id value = dictionary[key];
    if ([value isKindOfClass:[NSNumber class]]) {
        return value;
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *trimmed = [(NSString *)value stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length == 0) {
            return nil;
        }
        NSScanner *scanner = [NSScanner scannerWithString:trimmed];
        double parsed = 0.0;
        if ([scanner scanDouble:&parsed] && scanner.isAtEnd) {
            return @(parsed);
        }
    }
    return nil;
}

+ (NSInteger)integerForKey:(NSString *)key
              inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
              defaultValue:(NSInteger)defaultValue {
    NSNumber *number = [self numberForKey:key inDictionary:dictionary];
    return number != nil ? number.integerValue : defaultValue;
}

+ (long long)longLongForKey:(NSString *)key
               inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
               defaultValue:(long long)defaultValue {
    NSNumber *number = [self numberForKey:key inDictionary:dictionary];
    return number != nil ? number.longLongValue : defaultValue;
}

+ (double)doubleForKey:(NSString *)key
          inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
          defaultValue:(double)defaultValue {
    NSNumber *number = [self numberForKey:key inDictionary:dictionary];
    return number != nil ? number.doubleValue : defaultValue;
}

+ (BOOL)boolForKey:(NSString *)key
      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
      defaultValue:(BOOL)defaultValue {
    if (![dictionary isKindOfClass:[NSDictionary class]] || key.length == 0) {
        return defaultValue;
    }
    id value = dictionary[key];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value boolValue];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *lower = [[(NSString *)value stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
        if ([lower isEqualToString:@"true"] || [lower isEqualToString:@"1"] || [lower isEqualToString:@"yes"]) {
            return YES;
        }
        if ([lower isEqualToString:@"false"] || [lower isEqualToString:@"0"] || [lower isEqualToString:@"no"]) {
            return NO;
        }
    }
    return defaultValue;
}

@end
