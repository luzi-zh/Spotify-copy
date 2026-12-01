//
//  SpotifySongURLService.m
//  Spotify
//

#import "SpotifySongURLService.h"
#import "SpotifyAPIClient.h"
#import "SpotifyAPITask.h"
#import "SpotifyJSON.h"
#import "SpotifyPlaybackCopy.h"
#import <YYModel/YYModel.h>

NSString * const SpotifySongURLServiceErrorDomain = @"SpotifySongURLServiceErrorDomain";

@interface SpotifyFreeTrialInfoDTO : NSObject <YYModel>
@property (nonatomic, assign) double start;
@property (nonatomic, assign) double end;
@end

@implementation SpotifyFreeTrialInfoDTO
@end

@interface SpotifySongURLEntryDTO : NSObject <YYModel>
@property (nonatomic, copy, nullable) NSString *url;
@property (nonatomic, assign) double time;
@property (nonatomic, strong, nullable) SpotifyFreeTrialInfoDTO *freeTrialInfo;
@end

@implementation SpotifySongURLEntryDTO
@end

@interface SpotifySongURLService ()

@property (nonatomic, assign, readwrite, getter=isLastResolvedTrialPreview) BOOL lastResolvedTrialPreview;
@property (nonatomic, assign, readwrite) NSTimeInterval lastResolvedTrialDuration;
@property (nonatomic, strong, nullable) SpotifyAPITask *requestTask;
@property (nonatomic, assign) NSUInteger requestSerial;

@end

@implementation SpotifySongURLService

- (void)fetchPlaybackURLForTrack:(SpotifyTrack *)track
                      completion:(SpotifySongURLServiceCompletion)completion {
    if (completion == nil) {
        return;
    }

    [self cancel];
    self.lastResolvedTrialPreview = NO;
    self.lastResolvedTrialDuration = 0.0;
    if (!track.isPlayable) {
        completion(nil, [self errorWithCode:SpotifySongURLServiceErrorUnsupportedTrack
                                    message:SpotifyPlaybackCopyUnsupportedTrack]);
        return;
    }

    long long songIdentifier = track.remoteSongID;
    if (songIdentifier <= 0 && track.remoteType == SpotifyTrackRemoteTypeSong) {
        songIdentifier = track.remoteID;
    }
    if (songIdentifier <= 0) {
        completion(nil, [self errorWithCode:SpotifySongURLServiceErrorUnsupportedTrack
                                    message:SpotifyPlaybackCopyUnsupportedTrack]);
        return;
    }

    NSUInteger requestSerial = self.requestSerial;
    __weak typeof(self) weakSelf = self;
    self.requestTask =
        [[SpotifyAPIClient sharedClient]
            GET:@"song/url/v1"
          query:@{
              @"id" : @(songIdentifier),
              @"level" : @"exhigh"
          }
    cachePolicy:SpotifyAPICachePolicyReloadIgnoringCache
allowingBusinessErrors:NO
     completion:^(NSDictionary<NSString *, id> *response, NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self || requestSerial != self.requestSerial) {
            return;
        }
        self.requestTask = nil;
        if (error) {
            completion(nil, error);
            return;
        }

        NSArray<NSDictionary<NSString *, id> *> *data =
            [SpotifyJSON dictionaryArrayForKey:@"data" inDictionary:response];
        SpotifySongURLEntryDTO *entry =
            [SpotifySongURLEntryDTO yy_modelWithDictionary:data.firstObject];
        if (![entry.url isKindOfClass:[NSString class]] || entry.url.length == 0) {
            completion(nil, [self errorWithCode:SpotifySongURLServiceErrorUnavailable
                                        message:SpotifyPlaybackCopyUnavailableTrack]);
            return;
        }

        NSURL *audioURL = [self secureURLFromString:entry.url];
        if (audioURL == nil) {
            completion(nil, [self errorWithCode:SpotifySongURLServiceErrorInvalidResponse
                                        message:SpotifyPlaybackCopyInvalidURL]);
            return;
        }
        BOOL isTrial = NO;
        NSTimeInterval trialDuration = 0.0;
        NSTimeInterval entrySeconds = entry.time > 0.0 ? (entry.time / 1000.0) : 0.0;
        if (entry.freeTrialInfo != nil &&
            (entry.freeTrialInfo.start > 0.0 || entry.freeTrialInfo.end > 0.0)) {
            isTrial = YES;
            if (entry.freeTrialInfo.end > entry.freeTrialInfo.start) {
                trialDuration = entry.freeTrialInfo.end - entry.freeTrialInfo.start;
            } else if (entrySeconds > 0.0) {
                trialDuration = entrySeconds;
            }
        } else if (entrySeconds > 0.0 && entrySeconds <= 60.0 &&
                   track.durationSeconds >= 90 &&
                   entrySeconds < (NSTimeInterval)track.durationSeconds * 0.5) {
            isTrial = YES;
            trialDuration = entrySeconds;
        }
        self.lastResolvedTrialPreview = isTrial;
        self.lastResolvedTrialDuration = trialDuration;
        completion(audioURL, nil);
    }];
}

- (void)cancel {
    self.requestSerial++;
    self.lastResolvedTrialPreview = NO;
    self.lastResolvedTrialDuration = 0.0;
    [self.requestTask cancel];
    self.requestTask = nil;
}

- (nullable NSURL *)secureURLFromString:(NSString *)URLString {
    NSURLComponents *components = [NSURLComponents componentsWithString:URLString];
    if (components == nil || components.host.length == 0) {
        return nil;
    }
    if ([components.scheme.lowercaseString isEqualToString:@"http"]) {
        components.scheme = @"https";
    }
    if (![components.scheme.lowercaseString isEqualToString:@"https"]) {
        return nil;
    }
    return components.URL;
}

- (NSError *)errorWithCode:(SpotifySongURLServiceErrorCode)code
                   message:(NSString *)message {
    return [NSError errorWithDomain:SpotifySongURLServiceErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey : message}];
}

@end
