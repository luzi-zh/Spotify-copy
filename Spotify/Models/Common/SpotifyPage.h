//
//  SpotifyPage.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyPage<__covariant ObjectType> : NSObject

@property (nonatomic, copy, readonly) NSArray<ObjectType> *items;
@property (nonatomic, assign, readonly) NSInteger offset;
@property (nonatomic, assign, readonly) NSInteger total;
@property (nonatomic, assign, readonly) BOOL hasMore;
@property (nonatomic, assign, readonly) NSInteger nextOffset;

+ (instancetype)emptyPage;

- (instancetype)initWithItems:(NSArray<ObjectType> *)items
                       offset:(NSInteger)offset
                        total:(NSInteger)total
                      hasMore:(BOOL)hasMore NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
