//
//  SpotifyHomeCategory.h
//  Spotify
//

#import <Foundation/Foundation.h>
#import "SpotifyTrack.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyHomeCategory : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *subtitle;
@property (nonatomic, copy, readonly) NSString *symbolName;
@property (nonatomic, copy, readonly) NSString *searchKeyword;
@property (nonatomic, assign, readonly) NSInteger paletteIndex;
@property (nonatomic, strong, readonly, nullable) SpotifyTrack *collection;

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                   collection:(SpotifyTrack *)collection;

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                   symbolName:(NSString *)symbolName
                searchKeyword:(NSString *)searchKeyword
                 paletteIndex:(NSInteger)paletteIndex
                   collection:(nullable SpotifyTrack *)collection;

@end

NS_ASSUME_NONNULL_END
