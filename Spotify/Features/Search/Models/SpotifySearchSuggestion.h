//
//  SpotifySearchSuggestion.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchSuggestion : NSObject

@property (nonatomic, copy, readonly) NSString *keyword;
@property (nonatomic, copy, readonly) NSString *detailText;
@property (nonatomic, assign, readonly) NSInteger rank;

- (instancetype)initWithKeyword:(NSString *)keyword
                     detailText:(NSString *)detailText
                           rank:(NSInteger)rank;

@end

NS_ASSUME_NONNULL_END
