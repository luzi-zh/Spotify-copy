//
//  SpotifyAccountSettingItem.m
//  Spotify
//

#import "SpotifyAccountSettingItem.h"

@interface SpotifyAccountSettingItem ()

@property (nonatomic, assign, readwrite) SpotifyAccountSettingIdentifier identifier;
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite, nullable) NSString *subtitle;
@property (nonatomic, copy, readwrite) NSString *symbol;
@property (nonatomic, assign, readwrite) SpotifyAccountSettingRowType rowType;
@property (nonatomic, copy, readwrite, nullable) NSString *value;
@property (nonatomic, assign, readwrite, getter=isOn) BOOL on;

@end

@implementation SpotifyAccountSettingItem

+ (instancetype)itemWithIdentifier:(SpotifyAccountSettingIdentifier)identifier
                             title:(NSString *)title
                          subtitle:(NSString *)subtitle
                            symbol:(NSString *)symbol
                           rowType:(SpotifyAccountSettingRowType)rowType
                             value:(NSString *)value
                                on:(BOOL)on {
    SpotifyAccountSettingItem *item = [[self alloc] init];
    item.identifier = identifier;
    item.title = title;
    item.subtitle = subtitle;
    item.symbol = symbol;
    item.rowType = rowType;
    item.value = value;
    item.on = on;
    return item;
}

@end
