//
//  SpotifyAPITask.m
//  Spotify
//

#import "SpotifyAPITask.h"

@interface SpotifyAPITask ()

@property (nonatomic, assign, readwrite, getter=isCancelled) BOOL cancelled;
@property (nonatomic, copy, nullable) dispatch_block_t cancelHandler;

@end

@implementation SpotifyAPITask

- (instancetype)initWithCancelHandler:(dispatch_block_t)cancelHandler {
    self = [super init];
    if (self) {
        _cancelHandler = [cancelHandler copy];
    }
    return self;
}

- (void)cancel {
    dispatch_block_t handler = nil;
    @synchronized (self) {
        if (_cancelled) {
            return;
        }
        _cancelled = YES;
        handler = _cancelHandler;
        _cancelHandler = nil;
    }
    if (handler) {
        handler();
    }
}

@end
