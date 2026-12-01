//
//  SpotifySearchSuggestion.m
//  Spotify
//

#import "SpotifySearchSuggestion.h"

@implementation SpotifySearchSuggestion

- (instancetype)initWithKeyword:(NSString *)keyword
                     detailText:(NSString *)detailText
                           rank:(NSInteger)rank {
    self = [super init];
    if (self) {
        _keyword = [keyword copy];
        _detailText = [detailText copy];
        _rank = rank;
    }
    return self;
}

@end
