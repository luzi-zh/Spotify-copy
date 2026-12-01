//
//  SpotifyProfileMenuItem.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyProfileMenuItem : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly, nullable) NSString *subtitle;
@property (nonatomic, copy, readonly) NSString *symbol;
@property (nonatomic, copy, readonly, nullable) NSString *badge;
@property (nonatomic, assign, readonly, getter=isDestructive) BOOL destructive;

+ (instancetype)itemWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                       symbol:(NSString *)symbol
                        badge:(nullable NSString *)badge
                  destructive:(BOOL)destructive;

@end

NS_ASSUME_NONNULL_END
