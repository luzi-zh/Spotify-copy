//
//  SpotifyProfileMenuItem.m
//  Spotify
//

#import "SpotifyProfileMenuItem.h"

@interface SpotifyProfileMenuItem ()

@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite, nullable) NSString *subtitle;
@property (nonatomic, copy, readwrite) NSString *symbol;
@property (nonatomic, copy, readwrite, nullable) NSString *badge;
@property (nonatomic, assign, readwrite, getter=isDestructive) BOOL destructive;

@end

@implementation SpotifyProfileMenuItem

+ (instancetype)itemWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                       symbol:(NSString *)symbol
                        badge:(NSString *)badge
                  destructive:(BOOL)destructive {
    SpotifyProfileMenuItem *item = [[self alloc] init];
    item.title = title;
    item.subtitle = subtitle;
    item.symbol = symbol;
    item.badge = badge;
    item.destructive = destructive;
    return item;
}

@end
