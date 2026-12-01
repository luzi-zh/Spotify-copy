//
//  SpotifyAudioEngineProtocol.h
//  Spotify
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class SpotifyTrack;

typedef void (^SpotifyAudioEngineProgressHandler)(
    NSTimeInterval currentTime,
    NSTimeInterval duration);
typedef void (^SpotifyAudioEngineStateHandler)(BOOL isPlaying);
typedef void (^SpotifyAudioEngineFailureHandler)(NSError *error);
typedef void (^SpotifyAudioEngineEndHandler)(void);

@protocol SpotifyAudioEngineProtocol <NSObject>

@property (nonatomic, assign, readonly) NSTimeInterval currentTime;
@property (nonatomic, assign, readonly) NSTimeInterval duration;
@property (nonatomic, assign, readonly, getter=isPlaying) BOOL playing;
@property (nonatomic, assign, readonly, getter=isTrialPreview) BOOL trialPreview;
@property (nonatomic, assign, readonly) NSTimeInterval trialDuration;

@property (nonatomic, copy, nullable) SpotifyAudioEngineProgressHandler progressHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineStateHandler stateHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineFailureHandler URLFailureHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineFailureHandler playbackFailureHandler;
@property (nonatomic, copy, nullable) SpotifyAudioEngineEndHandler endHandler;

- (void)loadTrack:(SpotifyTrack *)track autoplay:(BOOL)autoplay;
- (void)play;
- (void)pause;
- (void)seekToTime:(NSTimeInterval)time;
- (void)setRate:(float)rate;
- (void)synchronizePlaybackTime;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
