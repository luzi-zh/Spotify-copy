//
//  SpotifyPlaybackQueueState.m
//  Spotify
//

#import "SpotifyPlaybackQueueState.h"

static const NSTimeInterval SpotifyPreviousRestartThreshold = 4.0;

@interface SpotifyPlaybackQueueState ()

@property (nonatomic, strong) NSMutableArray<SpotifyTrack *> *sourceQueueStorage;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *playOrderStorage;
@property (nonatomic, copy, readwrite) NSArray<SpotifyTrack *> *queue;
@property (nonatomic, assign, readwrite) NSInteger currentIndex;
@property (nonatomic, assign, readwrite, getter=isShuffleEnabled) BOOL shuffleEnabled;
@property (nonatomic, copy, nullable) SpotifyPlaybackRandomIndexGenerator randomIndexGenerator;

@end

@implementation SpotifyPlaybackQueueState

- (instancetype)init {
    return [self initWithShuffleEnabled:NO randomIndexGenerator:nil];
}

- (instancetype)initWithShuffleEnabled:(BOOL)shuffleEnabled
                  randomIndexGenerator:(nullable SpotifyPlaybackRandomIndexGenerator)randomIndexGenerator {
    self = [super init];
    if (self) {
        _sourceQueueStorage = [NSMutableArray array];
        _playOrderStorage = [NSMutableArray array];
        _queue = @[];
        _currentIndex = 0;
        _shuffleEnabled = shuffleEnabled;
        _randomIndexGenerator = [randomIndexGenerator copy];
    }
    return self;
}

- (NSArray<SpotifyTrack *> *)sourceQueue {
    return [self.sourceQueueStorage copy];
}

- (NSArray<NSNumber *> *)playOrder {
    return [self.playOrderStorage copy];
}

- (NSUInteger)count {
    return self.playOrderStorage.count;
}

- (SpotifyTrack *)currentTrack {
    if (self.currentIndex < 0 || self.currentIndex >= (NSInteger)self.queue.count) {
        return nil;
    }
    return self.queue[(NSUInteger)self.currentIndex];
}

- (void)loadTracks:(NSArray<SpotifyTrack *> *)tracks
        startIndex:(NSInteger)startIndex {
    if (tracks.count == 0) {
        [self.sourceQueueStorage removeAllObjects];
        [self.playOrderStorage removeAllObjects];
        self.queue = @[];
        self.currentIndex = 0;
        return;
    }

    NSInteger safeIndex = MAX(0, MIN(startIndex, (NSInteger)tracks.count - 1));
    self.sourceQueueStorage = [tracks mutableCopy];

    if (self.isShuffleEnabled) {
        self.playOrderStorage = [self shuffledPlayOrderKeepingFirstSourceIndex:safeIndex
                                                                         count:tracks.count];
        self.currentIndex = 0;
    } else {
        self.playOrderStorage = [self linearPlayOrderWithCount:tracks.count];
        self.currentIndex = safeIndex;
    }
    [self rebuildQueue];
}

- (void)loadShuffledTracks:(NSArray<SpotifyTrack *> *)tracks {
    self.shuffleEnabled = YES;
    if (tracks.count == 0) {
        [self.sourceQueueStorage removeAllObjects];
        [self.playOrderStorage removeAllObjects];
        self.queue = @[];
        self.currentIndex = 0;
        return;
    }

    self.sourceQueueStorage = [tracks mutableCopy];
    NSMutableArray<NSNumber *> *order = [self linearPlayOrderWithCount:tracks.count];
    [self fisherYatesShuffleArray:order];
    self.playOrderStorage = order;
    self.currentIndex = 0;
    [self rebuildQueue];
}

- (BOOL)updateShuffleEnabled:(BOOL)shuffleEnabled {
    if (self.isShuffleEnabled == shuffleEnabled) {
        return NO;
    }
    self.shuffleEnabled = shuffleEnabled;

    if (self.playOrderStorage.count == 0) {
        return YES;
    }

    NSInteger currentSourceIndex = [self safeCurrentSourceIndex];
    if (shuffleEnabled) {
        self.playOrderStorage = [self shuffledPlayOrderKeepingFirstSourceIndex:currentSourceIndex
                                                                         count:self.sourceQueueStorage.count];
        self.currentIndex = 0;
    } else {
        self.playOrderStorage = [self linearPlayOrderWithCount:self.sourceQueueStorage.count];
        self.currentIndex = currentSourceIndex;
    }
    [self rebuildQueue];
    return YES;
}

- (BOOL)selectIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.playOrderStorage.count) {
        return NO;
    }
    self.currentIndex = index;
    return YES;
}

- (BOOL)insertTrackNext:(SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    if (self.playOrderStorage.count == 0) {
        [self loadTracks:@[track] startIndex:0];
        return YES;
    }

    NSInteger currentSourceIndex = [self safeCurrentSourceIndex];
    NSInteger insertSourceIndex = currentSourceIndex + 1;
    [self.sourceQueueStorage insertObject:track atIndex:(NSUInteger)insertSourceIndex];

    for (NSUInteger i = 0; i < self.playOrderStorage.count; i++) {
        NSInteger value = self.playOrderStorage[i].integerValue;
        if (value >= insertSourceIndex) {
            self.playOrderStorage[i] = @(value + 1);
        }
    }

    NSInteger insertPlayIndex = MIN(self.currentIndex + 1, (NSInteger)self.playOrderStorage.count);
    [self.playOrderStorage insertObject:@(insertSourceIndex) atIndex:(NSUInteger)insertPlayIndex];
    [self rebuildQueue];
    return YES;
}

- (BOOL)appendTrack:(SpotifyTrack *)track {
    if (track == nil) {
        return NO;
    }
    return [self appendTracks:@[track]];
}

- (BOOL)appendTracks:(NSArray<SpotifyTrack *> *)tracks {
    if (tracks.count == 0) {
        return NO;
    }
    if (self.playOrderStorage.count == 0) {
        [self loadTracks:tracks startIndex:0];
        return YES;
    }

    for (SpotifyTrack *track in tracks) {
        NSInteger newSourceIndex = (NSInteger)self.sourceQueueStorage.count;
        [self.sourceQueueStorage addObject:track];
        [self.playOrderStorage addObject:@(newSourceIndex)];
    }
    [self rebuildQueue];
    return YES;
}

- (SpotifyPlaybackQueueRemoveOutcome)removeTrackAtIndex:(NSInteger)index
                                             repeatMode:(SpotifyPlaybackRepeatMode)repeatMode {
    if (index < 0 || index >= (NSInteger)self.playOrderStorage.count) {
        return SpotifyPlaybackQueueRemoveOutcomeInvalid;
    }

    NSInteger removedSourceIndex = self.playOrderStorage[(NSUInteger)index].integerValue;
    [self.sourceQueueStorage removeObjectAtIndex:(NSUInteger)removedSourceIndex];
    [self.playOrderStorage removeObjectAtIndex:(NSUInteger)index];

    for (NSUInteger i = 0; i < self.playOrderStorage.count; i++) {
        NSInteger value = self.playOrderStorage[i].integerValue;
        if (value > removedSourceIndex) {
            self.playOrderStorage[i] = @(value - 1);
        }
    }
    [self rebuildQueue];

    if (self.playOrderStorage.count == 0) {
        self.currentIndex = 0;
        return SpotifyPlaybackQueueRemoveOutcomeEmptied;
    }

    if (index < self.currentIndex) {
        self.currentIndex -= 1;
        return SpotifyPlaybackQueueRemoveOutcomeRemovedOther;
    }
    if (index > self.currentIndex) {
        return SpotifyPlaybackQueueRemoveOutcomeRemovedOther;
    }

    if (self.currentIndex < (NSInteger)self.playOrderStorage.count) {
        return SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent;
    }

    if (repeatMode == SpotifyPlaybackRepeatModeAll) {
        self.currentIndex = 0;
        return SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent;
    }

    self.currentIndex = (NSInteger)self.playOrderStorage.count - 1;
    if (repeatMode == SpotifyPlaybackRepeatModeOne) {
        return SpotifyPlaybackQueueRemoveOutcomeReplacedCurrent;
    }
    return SpotifyPlaybackQueueRemoveOutcomeClampedCurrent;
}

- (BOOL)moveTrackFromIndex:(NSInteger)fromIndex toIndex:(NSInteger)toIndex {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (fromIndex < 0 || fromIndex >= count ||
        toIndex < 0 || toIndex >= count ||
        fromIndex == toIndex) {
        return NO;
    }

    if (!self.isShuffleEnabled) {
        SpotifyTrack *movedTrack = self.sourceQueueStorage[(NSUInteger)fromIndex];
        [self.sourceQueueStorage removeObjectAtIndex:(NSUInteger)fromIndex];
        [self.sourceQueueStorage insertObject:movedTrack atIndex:(NSUInteger)toIndex];
    } else {
        NSNumber *movedSourceIndex = self.playOrderStorage[(NSUInteger)fromIndex];
        [self.playOrderStorage removeObjectAtIndex:(NSUInteger)fromIndex];
        [self.playOrderStorage insertObject:movedSourceIndex atIndex:(NSUInteger)toIndex];
    }

    if (fromIndex == self.currentIndex) {
        self.currentIndex = toIndex;
    } else if (fromIndex < self.currentIndex && toIndex >= self.currentIndex) {
        self.currentIndex -= 1;
    } else if (fromIndex > self.currentIndex && toIndex <= self.currentIndex) {
        self.currentIndex += 1;
    }

    [self rebuildQueue];
    return YES;
}

- (BOOL)clearUpcoming {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (count == 0 || self.currentIndex >= count - 1) {
        return NO;
    }

    NSUInteger keepCount = (NSUInteger)(self.currentIndex + 1);
    NSArray<NSNumber *> *keptPlayOrder =
        [self.playOrderStorage subarrayWithRange:NSMakeRange(0, keepCount)];
    NSMutableIndexSet *keptSourceIndices = [NSMutableIndexSet indexSet];
    for (NSNumber *sourceIndexNumber in keptPlayOrder) {
        [keptSourceIndices addIndex:sourceIndexNumber.unsignedIntegerValue];
    }

    NSMutableArray<SpotifyTrack *> *newSourceQueue =
        [NSMutableArray arrayWithCapacity:keptSourceIndices.count];
    NSMutableDictionary<NSNumber *, NSNumber *> *sourceIndexMap =
        [NSMutableDictionary dictionaryWithCapacity:keptSourceIndices.count];
    for (NSUInteger oldIndex = 0; oldIndex < self.sourceQueueStorage.count; oldIndex++) {
        if ([keptSourceIndices containsIndex:oldIndex]) {
            sourceIndexMap[@(oldIndex)] = @(newSourceQueue.count);
            [newSourceQueue addObject:self.sourceQueueStorage[oldIndex]];
        }
    }

    NSMutableArray<NSNumber *> *remappedPlayOrder =
        [NSMutableArray arrayWithCapacity:keptPlayOrder.count];
    for (NSNumber *oldSourceIndex in keptPlayOrder) {
        NSNumber *mappedIndex = sourceIndexMap[oldSourceIndex];
        if (mappedIndex != nil) {
            [remappedPlayOrder addObject:mappedIndex];
        }
    }

    self.sourceQueueStorage = newSourceQueue;
    self.playOrderStorage = remappedPlayOrder;
    [self rebuildQueue];
    return YES;
}

- (SpotifyPlaybackQueueStepOutcome)stepNextWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode
                                                automatic:(BOOL)automatic {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (count == 0) {
        return SpotifyPlaybackQueueStepOutcomeNone;
    }

    if (automatic && repeatMode == SpotifyPlaybackRepeatModeOne) {
        return SpotifyPlaybackQueueStepOutcomeRestartCurrent;
    }

    BOOL atEnd = self.currentIndex >= count - 1;
    if (atEnd) {
        if (repeatMode == SpotifyPlaybackRepeatModeOff) {
            return automatic
                ? SpotifyPlaybackQueueStepOutcomeEndedAtBoundary
                : SpotifyPlaybackQueueStepOutcomeNone;
        }
        if (repeatMode == SpotifyPlaybackRepeatModeOne && count == 1) {
            return SpotifyPlaybackQueueStepOutcomeRestartCurrent;
        }
        self.currentIndex = 0;
        return SpotifyPlaybackQueueStepOutcomeMovedToTrack;
    }

    self.currentIndex += 1;
    return SpotifyPlaybackQueueStepOutcomeMovedToTrack;
}

- (SpotifyPlaybackQueueStepOutcome)stepPreviousWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode
                                                  currentTime:(NSTimeInterval)currentTime {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (count == 0) {
        return SpotifyPlaybackQueueStepOutcomeNone;
    }

    if (currentTime > SpotifyPreviousRestartThreshold) {
        return SpotifyPlaybackQueueStepOutcomeRestartCurrent;
    }

    if (self.currentIndex > 0) {
        self.currentIndex -= 1;
        return SpotifyPlaybackQueueStepOutcomeMovedToTrack;
    }

    if (repeatMode == SpotifyPlaybackRepeatModeOff || count == 1) {
        return SpotifyPlaybackQueueStepOutcomeRestartCurrent;
    }

    self.currentIndex = count - 1;
    return SpotifyPlaybackQueueStepOutcomeMovedToTrack;
}

- (BOOL)canStepNextWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (count == 0) {
        return NO;
    }
    if (self.currentIndex < count - 1) {
        return YES;
    }
    return repeatMode != SpotifyPlaybackRepeatModeOff;
}

- (BOOL)canStepPreviousWithRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode {
    NSInteger count = (NSInteger)self.playOrderStorage.count;
    if (count == 0) {
        return NO;
    }
    if (self.currentIndex > 0) {
        return YES;
    }
    return repeatMode != SpotifyPlaybackRepeatModeOff;
}

#pragma mark - Private Helpers

- (NSInteger)safeCurrentSourceIndex {
    if (self.playOrderStorage.count == 0) {
        return 0;
    }
    NSInteger safePlayIndex =
        MAX(0, MIN(self.currentIndex, (NSInteger)self.playOrderStorage.count - 1));
    NSInteger sourceIndex = self.playOrderStorage[(NSUInteger)safePlayIndex].integerValue;
    return MAX(0, MIN(sourceIndex, (NSInteger)self.sourceQueueStorage.count - 1));
}

- (NSMutableArray<NSNumber *> *)linearPlayOrderWithCount:(NSUInteger)count {
    NSMutableArray<NSNumber *> *order = [NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i = 0; i < count; i++) {
        [order addObject:@(i)];
    }
    return order;
}

- (NSMutableArray<NSNumber *> *)shuffledPlayOrderKeepingFirstSourceIndex:(NSInteger)firstSourceIndex
                                                                   count:(NSUInteger)count {
    NSMutableArray<NSNumber *> *remaining = [NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i = 0; i < count; i++) {
        if ((NSInteger)i != firstSourceIndex) {
            [remaining addObject:@(i)];
        }
    }
    [self fisherYatesShuffleArray:remaining];
    [remaining insertObject:@(firstSourceIndex) atIndex:0];
    return remaining;
}

- (void)fisherYatesShuffleArray:(NSMutableArray<NSNumber *> *)array {
    for (NSInteger index = (NSInteger)array.count - 1; index > 0; index--) {
        NSUInteger upperBound = (NSUInteger)(index + 1);
        NSUInteger swapIndex = self.randomIndexGenerator
            ? self.randomIndexGenerator(upperBound) % upperBound
            : (NSUInteger)arc4random_uniform((uint32_t)upperBound);
        if ((NSInteger)swapIndex != index) {
            [array exchangeObjectAtIndex:(NSUInteger)index
                       withObjectAtIndex:swapIndex];
        }
    }
}

- (void)rebuildQueue {
    NSMutableArray<SpotifyTrack *> *resolved =
        [NSMutableArray arrayWithCapacity:self.playOrderStorage.count];
    for (NSNumber *sourceIndexNumber in self.playOrderStorage) {
        NSUInteger sourceIndex = sourceIndexNumber.unsignedIntegerValue;
        if (sourceIndex < self.sourceQueueStorage.count) {
            [resolved addObject:self.sourceQueueStorage[sourceIndex]];
        }
    }
    self.queue = [resolved copy];
}

@end
