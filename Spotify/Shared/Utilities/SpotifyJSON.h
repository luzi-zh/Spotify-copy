//
//  SpotifyJSON.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyJSON : NSObject

+ (nullable NSDictionary<NSString *, id> *)dictionaryFromObject:(nullable id)object;
+ (nullable NSDictionary<NSString *, id> *)dictionaryForKey:(NSString *)key
                                               inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary;
+ (NSArray<id> *)arrayForKey:(NSString *)key
                inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary;
+ (NSArray<NSDictionary<NSString *, id> *> *)dictionaryArrayForKey:(NSString *)key
                                                      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary;
+ (NSArray<NSDictionary<NSString *, id> *> *)dictionaryArrayFromObject:(nullable id)object;

+ (nullable NSString *)stringForKey:(NSString *)key
                       inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary;
+ (NSString *)nonEmptyStringForKey:(NSString *)key
                      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
                          fallback:(NSString *)fallback;

+ (nullable NSNumber *)numberForKey:(NSString *)key
                       inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary;
+ (NSInteger)integerForKey:(NSString *)key
              inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
              defaultValue:(NSInteger)defaultValue;
+ (long long)longLongForKey:(NSString *)key
               inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
               defaultValue:(long long)defaultValue;
+ (double)doubleForKey:(NSString *)key
          inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
          defaultValue:(double)defaultValue;
+ (BOOL)boolForKey:(NSString *)key
      inDictionary:(nullable NSDictionary<NSString *, id> *)dictionary
      defaultValue:(BOOL)defaultValue;

@end

NS_ASSUME_NONNULL_END
