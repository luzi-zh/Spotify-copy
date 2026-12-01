//
//  SpotifyLyrics.m
//  Spotify
//

#import "SpotifyLyrics.h"

@implementation SpotifyLyrics

- (instancetype)initWithLines:(NSArray<SpotifyLyricLine *> *)lines
               hasTimedLyrics:(BOOL)hasTimedLyrics
                    creditText:(NSString *)creditText {
    self = [super init];
    if (self) {
        _lines = [lines copy];
        _hasTimedLyrics = hasTimedLyrics;
        _creditText = [creditText copy];
    }
    return self;
}

- (NSInteger)lineIndexAtTime:(NSTimeInterval)time {
    if (!self.hasTimedLyrics || self.lines.count == 0 ||
        time < self.lines.firstObject.timestamp) {
        return NSNotFound;
    }

    NSInteger low = 0;
    NSInteger high = (NSInteger)self.lines.count - 1;
    NSInteger result = NSNotFound;
    while (low <= high) {
        NSInteger middle = low + (high - low) / 2;
        if (self.lines[middle].timestamp <= time) {
            result = middle;
            low = middle + 1;
        } else {
            high = middle - 1;
        }
    }
    return result;
}

@end
