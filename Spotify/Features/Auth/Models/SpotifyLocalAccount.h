//
//  SpotifyLocalAccount.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import <YYModel/YYModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLocalAccount : NSObject <YYModel>

@property (nonatomic, copy, readonly) NSString *phone;
@property (nonatomic, copy, readonly) NSString *nickname;
@property (nonatomic, copy, readonly) NSString *passwordSalt;
@property (nonatomic, copy, readonly) NSString *passwordHash;
@property (nonatomic, assign, readonly) NSTimeInterval createdAt;
@property (nonatomic, assign, readonly) NSTimeInterval lastLoginAt;

- (instancetype)init NS_UNAVAILABLE;
- (instancetype)initWithPhone:(NSString *)phone
                     nickname:(NSString *)nickname
                 passwordSalt:(NSString *)passwordSalt
                 passwordHash:(NSString *)passwordHash
                    createdAt:(NSTimeInterval)createdAt
                  lastLoginAt:(NSTimeInterval)lastLoginAt NS_DESIGNATED_INITIALIZER;

- (NSDictionary<NSString *, id> *)dictionaryRepresentation;
+ (nullable instancetype)accountFromDictionary:(NSDictionary<NSString *, id> *)dictionary;

- (NSString *)maskedPhone;

@end

NS_ASSUME_NONNULL_END
