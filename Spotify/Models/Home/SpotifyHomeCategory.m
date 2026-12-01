//
//  SpotifyHomeCategory.m
//  Spotify
//

#import "SpotifyHomeCategory.h"

@implementation SpotifyHomeCategory

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                   collection:(SpotifyTrack *)collection {
    return [self initWithTitle:title
                      subtitle:subtitle
                    symbolName:symbolName
                 searchKeyword:title
                  paletteIndex:collection.paletteIndex
                    collection:collection];
}

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                searchKeyword:(NSString *)searchKeyword
                 paletteIndex:(NSInteger)paletteIndex
                   collection:(nullable SpotifyTrack *)collection {
    self = [super init];
    if (self) {
        _title = [title copy];
        _subtitle = [subtitle copy];
        _symbolName = [symbolName copy];
        _searchKeyword = [searchKeyword copy];
        _paletteIndex = paletteIndex;
        _collection = collection;
    }
    return self;
}

@end
