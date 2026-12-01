//
//  SpotifyMockAudioEngine.h
//  SpotifyTests
//

#import <Foundation/Foundation.h>
#import "SpotifyAudioEngineProtocol.h"

NS_ASSUME_NONNULL_BEGIN

@interface SpotifyMockAudioEngine : NSObject <SpotifyAudioEngineProtocol>

@property (nonatomic, assign, readwrite) NSTimeInterval currentTime;
@property (nonatomic, assign, readwrite) NSTimeInterval duration;
@property (nonatomic, assign, readwrite, getter=isPlaying) BOOL playing;
@property (nonatomic, assign, readwrite, getter=isTrialPreview) BOOL trialPreview;
@property (nonatomic, assign, readwrite) NSTimeInterval trialDuration;
@property (nonatomic, strong, nullable) SpotifyTrack *loadedTrack;
@property (nonatomic, assign) BOOL lastAutoplay;
@property (nonatomic, assign) NSInteger loadCount;
@property (nonatomic, assign) NSInteger stopCount;
@property (nonatomic, assign) NSInteger playCount;
@property (nonatomic, assign) NSInteger pauseCount;
@property (nonatomic, assign) NSInteger synchronizeCount;
@property (nonatomic, assign) NSTimeInterval lastSeekTime;
@property (nonatomic, copy, nullable) SpotifyAudioEngineProgressHandler progressHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineStateHandler stateHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineFailureHandler URLFailureHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineFailureHandler playbackFailureHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineEndHandler endHandler;

- (void)simulateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration;
- (void)simulateEnd;
- (void)simulateURLFailure:(NSError *)error;
- (void)simulatePlaybackFailure:(NSError *)error;

@end

NS_ASSUME_NONNULL_END
