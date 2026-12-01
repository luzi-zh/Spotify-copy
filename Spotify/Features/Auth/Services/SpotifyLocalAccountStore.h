//
//  SpotifyLocalAccountStore.h
//  Spotify
//

#import <Foundation/Foundation.h>

@class SpotifyLocalAccount;

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLocalAccountStore : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyLocalAccount *> *accounts;
@property (nonatomic, copy, readonly, nullable) NSString *lastUsedPhone;

+ (instancetype)sharedStore;
- (instancetype)initWithUserDefaults:(NSUserDefaults *)userDefaults NS_DESIGNATED_INITIALIZER;

- (nullable SpotifyLocalAccount *)accountForPhone:(NSString *)phone;
- (BOOL)hasAccountForPhone:(NSString *)phone;

- (nullable SpotifyLocalAccount *)registerAccountWithPhone:(NSString *)phone
                                                  nickname:(NSString *)nickname
                                                  password:(NSString *)password
                                                     error:(NSError * _Nullable * _Nullable)error;
- (nullable SpotifyLocalAccount *)recordLoginForPhone:(NSString *)phone
                                                error:(NSError * _Nullable * _Nullable)error;
- (BOOL)verifyPassword:(NSString *)password forPhone:(NSString *)phone;
- (BOOL)updateNickname:(NSString *)nickname forPhone:(NSString *)phone;
- (BOOL)removeAccountForPhone:(NSString *)phone;

@end

NS_ASSUME_NONNULL_END
