//
//  SpotifyLaunchConfiguration.m
//  Spotify
//

#import "SpotifyLaunchConfiguration.h"
#import <TargetConditionals.h>

static NSString * const SpotifyDefaultSimulatorAPIBaseURL = @"http://localhost:3000";
static NSString * const SpotifyDefaultDeviceAPIBaseURL = @"http://192.168.1.205:3000";

@implementation SpotifyLaunchConfiguration

+ (NSString *)apiBaseURLString {
#if DEBUG
    NSString *environmentURL =
        [NSProcessInfo processInfo].environment[@"SPOTIFY_API_BASE_URL"];
    if (environmentURL.length > 0) {
        return environmentURL;
    }
#endif
#if TARGET_OS_SIMULATOR
    return SpotifyDefaultSimulatorAPIBaseURL;
#else
    return SpotifyDefaultDeviceAPIBaseURL;
#endif
}

+ (NSInteger)initialTabIndex {
#if DEBUG
    NSString *value = [NSProcessInfo processInfo].environment[@"SPOTIFY_INITIAL_TAB"];
    if (value.length > 0) {
        return MAX(0, MIN(2, value.integerValue));
    }
#endif
    return 0;
}

+ (NSInteger)homeFilterIndex {
#if DEBUG
    NSString *value = [NSProcessInfo processInfo].environment[@"SPOTIFY_HOME_FILTER"];
    if (value.length > 0) {
        return MAX(0, MIN(3, value.integerValue));
    }
#endif
    return -1;
}

+ (BOOL)shouldAutoplay {
#if DEBUG
    return [[NSProcessInfo processInfo].environment[@"SPOTIFY_AUTOPLAY"] boolValue];
#else
    return NO;
#endif
}

+ (BOOL)shouldPresentProfileDrawer {
#if DEBUG
    return [[NSProcessInfo processInfo].environment[@"SPOTIFY_OPEN_PROFILE"] boolValue];
#else
    return NO;
#endif
}

#if DEBUG
+ (NSString *)debugSearchQuery {
    return [NSProcessInfo processInfo].environment[@"SPOTIFY_SEARCH_QUERY"];
}

+ (BOOL)shouldPresentQueue {
    return [[NSProcessInfo processInfo].environment[@"SPOTIFY_OPEN_QUEUE"] boolValue];
}

+ (BOOL)shouldPresentLyrics {
    return [[NSProcessInfo processInfo].environment[@"SPOTIFY_OPEN_LYRICS"] boolValue];
}

+ (NSString *)debugAccountDestination {
    return [NSProcessInfo processInfo].environment[@"SPOTIFY_ACCOUNT_PAGE"];
}
#endif

+ (void)handleDebugPresentationWithScrollBlock:(void (^)(void))scrollBlock
                                openPlayerBlock:(void (^)(void))openPlayerBlock
                                openDetailBlock:(void (^)(void))openDetailBlock {
#if DEBUG
    NSDictionary<NSString *, NSString *> *environment = [NSProcessInfo processInfo].environment;
    if ([environment[@"SPOTIFY_OPEN_PLAYER"] boolValue] ||
        [self shouldPresentLyrics]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), openPlayerBlock);
    } else if ([environment[@"SPOTIFY_OPEN_DETAIL"] boolValue]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), openDetailBlock);
    }
    if ([environment[@"SPOTIFY_SCROLL_SHELF"] boolValue]) {
        scrollBlock();
    }
#endif
}

@end
