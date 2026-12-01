//
//  SpotifyLyricLine.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyricLine : NSObject

@property (nonatomic, assign, readonly) NSTimeInterval timestamp;
@property (nonatomic, copy, readonly) NSString *text;
@property (nonatomic, copy, readonly, nullable) NSString *translation;

- (instancetype)initWithTimestamp:(NSTimeInterval)timestamp
                             text:(NSString *)text
                      translation:(nullable NSString *)translation;

@end

NS_ASSUME_NONNULL_END
