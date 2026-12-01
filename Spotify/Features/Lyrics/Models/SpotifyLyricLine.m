//
//  SpotifyLyricLine.m
//  Spotify
//

#import "SpotifyLyricLine.h"

@implementation SpotifyLyricLine

- (instancetype)initWithTimestamp:(NSTimeInterval)timestamp
                             text:(NSString *)text
                      translation:(NSString *)translation {
    self = [super init];
    if (self) {
        _timestamp = timestamp;
        _text = [text copy];
        _translation = [translation copy];
    }
    return self;
}

@end
