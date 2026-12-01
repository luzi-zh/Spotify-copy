//
//  SpotifyMockAudioEngine.m
//  SpotifyTests
//

#import "SpotifyMockAudioEngine.h"
#import "SpotifyTrack.h"

@implementation SpotifyMockAudioEngine

@synthesize progressHandler = _progressHandler;
@synthesize stateHandler = _stateHandler;
@synthesize URLFailureHandler = _URLFailureHandler;
@synthesize playbackFailureHandler = _playbackFailureHandler;
@synthesize endHandler = _endHandler;

- (void)loadTrack:(SpotifyTrack *)track autoplay:(BOOL)autoplay {
    self.loadCount++;
    self.loadedTrack = track;
    self.lastAutoplay = autoplay;
    self.currentTime = 0.0;
    self.duration = MAX(1.0, (NSTimeInterval)track.durationSeconds);
    self.trialPreview = NO;
    self.trialDuration = 0.0;
    self.playing = autoplay;
}

- (void)play {
    self.playCount++;
    self.playing = YES;
}

- (void)pause {
    self.pauseCount++;
    self.playing = NO;
}

- (void)seekToTime:(NSTimeInterval)time {
    self.lastSeekTime = time;
    self.currentTime = time;
}

- (void)setRate:(float)rate {
    self.playing = rate > 0.0f;
}

- (void)synchronizePlaybackTime {
    self.synchronizeCount++;
}

- (void)stop {
    self.stopCount++;
    self.loadedTrack = nil;
    self.currentTime = 0.0;
    self.duration = 0.0;
    self.trialPreview = NO;
    self.trialDuration = 0.0;
    self.playing = NO;
}

- (void)simulateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration {
    self.currentTime = currentTime;
    self.duration = duration;
    if (self.progressHandler) {
        self.progressHandler(currentTime, duration);
    }
}

- (void)simulateEnd {
    if (self.endHandler) {
        self.endHandler();
    }
}

- (void)simulateURLFailure:(NSError *)error {
    if (self.URLFailureHandler) {
        self.URLFailureHandler(error);
    }
}

- (void)simulatePlaybackFailure:(NSError *)error {
    if (self.playbackFailureHandler) {
        self.playbackFailureHandler(error);
    }
}

@end
