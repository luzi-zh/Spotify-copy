//
//  SpotifySearchCategoryModel.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifySearchCategoryModel : NSObject

- (NSArray<NSDictionary<NSString *, id> *> *)categoriesMatchingQuery:(NSString *)query;

@end

NS_ASSUME_NONNULL_END
