//
//  SpotifyLocalAccount.m
//  Spotify
//

#import "SpotifyLocalAccount.h"

@interface SpotifyLocalAccount ()

@property (nonatomic, copy, readwrite) NSString *phone;
@property (nonatomic, copy, readwrite) NSString *nickname;
@property (nonatomic, copy, readwrite) NSString *passwordSalt;
@property (nonatomic, copy, readwrite) NSString *passwordHash;
@property (nonatomic, assign, readwrite) NSTimeInterval createdAt;
@property (nonatomic, assign, readwrite) NSTimeInterval lastLoginAt;

@end

@implementation SpotifyLocalAccount

- (instancetype)initWithPhone:(NSString *)phone
                     nickname:(NSString *)nickname
                 passwordSalt:(NSString *)passwordSalt
                 passwordHash:(NSString *)passwordHash
                    createdAt:(NSTimeInterval)createdAt
                  lastLoginAt:(NSTimeInterval)lastLoginAt {
    self = [super init];
    if (self) {
        _phone = [phone copy] ?: @"";
        _nickname = [nickname copy] ?: @"";
        _passwordSalt = [passwordSalt copy] ?: @"";
        _passwordHash = [passwordHash copy] ?: @"";
        _createdAt = createdAt;
        _lastLoginAt = lastLoginAt;
    }
    return self;
}

- (BOOL)modelCustomTransformFromDictionary:(NSDictionary *)dic {
    if (_phone.length == 0 || _nickname.length == 0) {
        return NO;
    }
    if (_passwordSalt == nil) {
        _passwordSalt = @"";
    }
    if (_passwordHash == nil) {
        _passwordHash = @"";
    }
    id rawLastLoginAt = dic[@"lastLoginAt"];
    if (rawLastLoginAt == nil || rawLastLoginAt == NSNull.null) {
        _lastLoginAt = _createdAt;
    }
    return YES;
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation {
    id jsonObject = [self yy_modelToJSONObject];
    return [jsonObject isKindOfClass:[NSDictionary class]] ? jsonObject : @{};
}

+ (nullable instancetype)accountFromDictionary:(NSDictionary<NSString *, id> *)dictionary {
    if (![dictionary isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    return [self yy_modelWithDictionary:dictionary];
}

- (NSString *)maskedPhone {
    if (self.phone.length != 11) {
        return self.phone;
    }
    NSString *prefix = [self.phone substringToIndex:3];
    NSString *suffix = [self.phone substringFromIndex:7];
    return [NSString stringWithFormat:@"%@****%@", prefix, suffix];
}

@end
