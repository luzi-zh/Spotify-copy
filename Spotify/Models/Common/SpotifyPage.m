//
//  SpotifyPage.m
//  Spotify
//

#import "SpotifyPage.h"

@interface SpotifyPage ()

@property (nonatomic, copy, readwrite) NSArray *items;
@property (nonatomic, assign, readwrite) NSInteger offset;
@property (nonatomic, assign, readwrite) NSInteger total;
@property (nonatomic, assign, readwrite) BOOL hasMore;

@end

@implementation SpotifyPage

+ (instancetype)emptyPage {
    return [[self alloc] initWithItems:@[] offset:0 total:0 hasMore:NO];
}

- (instancetype)initWithItems:(NSArray *)items
                       offset:(NSInteger)offset
                        total:(NSInteger)total
                      hasMore:(BOOL)hasMore {
    self = [super init];
    if (self) {
        _items = [items copy] ?: @[];
        _offset = MAX(0, offset);
        _total = MAX(0, total);
        _hasMore = hasMore;
    }
    return self;
}

- (NSInteger)nextOffset {
    return self.offset + (NSInteger)self.items.count;
}

@end
