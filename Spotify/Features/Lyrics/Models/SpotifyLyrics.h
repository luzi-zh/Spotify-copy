//
//  SpotifyLyrics.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyLyricLine.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyLyrics : NSObject

@property (nonatomic, copy, readonly) NSArray<SpotifyLyricLine *> *lines;
@property (nonatomic, assign, readonly) BOOL hasTimedLyrics;
@property (nonatomic, copy, readonly, nullable) NSString *creditText;

- (instancetype)initWithLines:(NSArray<SpotifyLyricLine *> *)lines
               hasTimedLyrics:(BOOL)hasTimedLyrics
                    creditText:(nullable NSString *)creditText;

- (NSInteger)lineIndexAtTime:(NSTimeInterval)time;

@end

NS_ASSUME_NONNULL_END
