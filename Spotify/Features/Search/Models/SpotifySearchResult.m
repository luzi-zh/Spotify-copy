//
//  SpotifySearchResult.m
//  Spotify
//

#import "SpotifySearchResult.h"

@implementation SpotifySearchResult

- (instancetype)initWithTrack:(SpotifyTrack *)track
                         kind:(SpotifySearchResultKind)kind
                    typeTitle:(NSString *)typeTitle {
    self = [super init];
    if (self) {
        _track = track;
        _kind = kind;
        _typeTitle = [typeTitle copy];
    }
    return self;
}

@end
