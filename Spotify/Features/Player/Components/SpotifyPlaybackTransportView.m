//
//  SpotifyPlaybackTransportView.m
//  Spotify
//

#import "SpotifyPlaybackTransportView.h"
#import <AVKit/AVKit.h>
#import "SpotifyPlayButton.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyTappableSlider : UISlider

@property (nonatomic, copy, nullable) void (^onTrackingBegan)(void);
@property (nonatomic, copy, nullable) void (^trackJumpHandler)(CGFloat progress);

- (CGFloat)progressForPoint:(CGPoint)point;

@end

@implementation SpotifyTappableSlider

- (CGRect)trackRectForBounds:(CGRect)bounds {
    CGRect rect = [super trackRectForBounds:bounds];
    CGFloat trackHeight = 4.0;
    rect.origin.y = (CGRectGetHeight(bounds) - trackHeight) / 2.0;
    rect.size.height = trackHeight;
    return rect;
}

- (CGFloat)progressForPoint:(CGPoint)point {
    CGRect trackRect = [self trackRectForBounds:self.bounds];
    if (CGRectGetWidth(trackRect) <= 0.0) {
        trackRect = self.bounds;
    }
    CGFloat width = CGRectGetWidth(trackRect);
    if (width <= 0.0) {
        return 0.0;
    }
    CGFloat ratio = (point.x - CGRectGetMinX(trackRect)) / width;
    return MIN(1.0, MAX(0.0, ratio));
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint point = [touch locationInView:self];
    CGRect trackRect = [self trackRectForBounds:self.bounds];
    CGRect thumbRect = [self thumbRectForBounds:self.bounds
                                      trackRect:trackRect
                                          value:self.value];
    BOOL touchedThumb = CGRectContainsPoint(CGRectInset(thumbRect, -12.0, -12.0), point);
    if (!touchedThumb) {
        CGFloat progress = [self progressForPoint:point];
        float targetValue =
            self.minimumValue + (float)progress * (self.maximumValue - self.minimumValue);
        [self setValue:targetValue animated:NO];
        BOOL began = [super beginTrackingWithTouch:touch withEvent:event];
        if (began) {
            if (self.onTrackingBegan) {
                self.onTrackingBegan();
            }
            return YES;
        }
        if (self.trackJumpHandler) {
            self.trackJumpHandler(progress);
        }
        return NO;
    }

    BOOL began = [super beginTrackingWithTouch:touch withEvent:event];
    if (began && self.onTrackingBegan) {
        self.onTrackingBegan();
    }
    return began;
}

@end

@interface SpotifyPlaybackTransportView () <UIGestureRecognizerDelegate>

@property (nonatomic, strong) SpotifyPlayButton *playButton;
@property (nonatomic, strong) UIButton *shuffleButton;
@property (nonatomic, strong) UIButton *repeatButton;
@property (nonatomic, strong) UIView *shuffleDot;
@property (nonatomic, strong) UIView *repeatDot;
@property (nonatomic, strong) SpotifyTappableSlider *progressSlider;
@property (nonatomic, strong) UILabel *currentTimeLabel;
@property (nonatomic, strong) UILabel *remainingTimeLabel;
@property (nonatomic, strong) UIButton *shareButton;
@property (nonatomic, assign, readwrite, getter=isScrubbing) BOOL scrubbing;
@property (nonatomic, assign) BOOL sliderHandledCurrentTouch;
@property (nonatomic, assign) NSTimeInterval playbackDuration;
@property (nonatomic, assign) CGFloat lastReportedProgress;

@end

@implementation SpotifyPlaybackTransportView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _playbackDuration = 1.0;
        _lastReportedProgress = 0.0;
        [self buildView];
    }
    return self;
}

- (void)buildView {
    UIView *progressView = [self makeProgressView];
    UIView *controlsView = [self makeControlsView];
    UIView *bottomActions = [self makeBottomActions];
    [self addSubview:progressView];
    [self addSubview:controlsView];
    [self addSubview:bottomActions];

    [progressView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.top.equalTo(self);
        make.height.mas_equalTo(48.0);
    }];
    [controlsView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(progressView.mas_bottom).offset(8.0);
        make.left.equalTo(self).offset(-6.0);
        make.right.equalTo(self).offset(6.0);
        make.height.mas_equalTo(76.0);
    }];
    [bottomActions mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(controlsView.mas_bottom).offset(10.0);
        make.left.equalTo(self).offset(10.0);
        make.right.equalTo(self).offset(-10.0);
        make.bottom.equalTo(self);
        make.height.mas_equalTo(38.0);
    }];
}

- (UIButton *)makeIconButtonWithSymbol:(NSString *)symbol
                                  size:(CGFloat)size
                                action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setImage:[SpotifyTheme symbolNamed:symbol
                                          size:size
                                        weight:UIImageSymbolWeightSemibold]
            forState:UIControlStateNormal];
    button.tintColor = [SpotifyTheme primaryText];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (UIView *)makeProgressView {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    _progressSlider = [[SpotifyTappableSlider alloc] initWithFrame:CGRectZero];
    _progressSlider.minimumTrackTintColor = [SpotifyTheme primaryText];
    _progressSlider.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.22];
    _progressSlider.thumbTintColor = [SpotifyTheme primaryText];
    [_progressSlider setThumbImage:[self sliderThumbImageWithDiameter:12.0]
                          forState:UIControlStateNormal];
    [_progressSlider setThumbImage:[self sliderThumbImageWithDiameter:16.0]
                          forState:UIControlStateHighlighted];
    _progressSlider.continuous = YES;
    _progressSlider.accessibilityLabel = @"播放进度";
    __weak typeof(self) weakSelf = self;
    _progressSlider.onTrackingBegan = ^{
        weakSelf.sliderHandledCurrentTouch = YES;
    };
    _progressSlider.trackJumpHandler = ^(CGFloat progress) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.sliderHandledCurrentTouch = YES;
        self.scrubbing = NO;
        [self triggerLightImpact];
        [self updateScrubUIForProgress:progress];
        [self commitProgress:progress];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.sliderHandledCurrentTouch = NO;
        });
    };
    UITapGestureRecognizer *tapGesture =
        [[UITapGestureRecognizer alloc] initWithTarget:self
                                                action:@selector(progressSliderTapped:)];
    tapGesture.cancelsTouchesInView = NO;
    tapGesture.delegate = self;
    [_progressSlider addGestureRecognizer:tapGesture];
    [_progressSlider addTarget:self
                        action:@selector(progressChanged:)
              forControlEvents:UIControlEventValueChanged];
    [_progressSlider addTarget:self
                        action:@selector(progressTouchDown:)
              forControlEvents:UIControlEventTouchDown];
    [_progressSlider addTarget:self
                        action:@selector(progressTouchUpInside:)
              forControlEvents:UIControlEventTouchUpInside];
    [_progressSlider addTarget:self
                        action:@selector(progressTouchUpOutside:)
              forControlEvents:UIControlEventTouchUpOutside];
    [_progressSlider addTarget:self
                        action:@selector(progressTouchCancel:)
              forControlEvents:UIControlEventTouchCancel];
    [container addSubview:_progressSlider];

    _currentTimeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _currentTimeLabel.textColor = [SpotifyTheme secondaryText];
    _currentTimeLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.0 weight:UIFontWeightMedium];
    [container addSubview:_currentTimeLabel];

    _remainingTimeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _remainingTimeLabel.textColor = [SpotifyTheme secondaryText];
    _remainingTimeLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.0 weight:UIFontWeightMedium];
    _remainingTimeLabel.textAlignment = NSTextAlignmentRight;
    [container addSubview:_remainingTimeLabel];

    [_progressSlider mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.top.equalTo(container);
        make.height.mas_equalTo(30.0);
    }];
    [_currentTimeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(container);
        make.top.equalTo(_progressSlider.mas_bottom).offset(1.0);
        make.width.mas_equalTo(50.0);
        make.height.mas_equalTo(14.0);
    }];
    [_remainingTimeLabel mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(container);
        make.top.equalTo(_currentTimeLabel);
        make.width.mas_equalTo(50.0);
        make.height.mas_equalTo(14.0);
    }];
    return container;
}

- (UIView *)makeControlsView {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    _shuffleButton = [self makeIconButtonWithSymbol:@"shuffle"
                                               size:17.0
                                             action:@selector(shuffleTapped:)];
    _shuffleButton.tintColor = [SpotifyTheme secondaryText];
    _shuffleButton.accessibilityLabel = @"随机播放";

    UIButton *previousButton =
        [self makeIconButtonWithSymbol:@"backward.end.fill"
                                  size:23.0
                                action:@selector(previousTapped:)];
    previousButton.accessibilityLabel = @"上一首";
    _playButton = [[SpotifyPlayButton alloc] initWithDiameter:66.0];
    [_playButton addTarget:self
                    action:@selector(playTapped:)
          forControlEvents:UIControlEventTouchUpInside];
    UIButton *nextButton =
        [self makeIconButtonWithSymbol:@"forward.end.fill"
                                  size:23.0
                                action:@selector(nextTapped:)];
    nextButton.accessibilityLabel = @"下一首";
    _repeatButton = [self makeIconButtonWithSymbol:@"repeat"
                                              size:17.0
                                            action:@selector(repeatTapped:)];
    _repeatButton.tintColor = [SpotifyTheme secondaryText];
    _repeatButton.accessibilityLabel = @"循环播放";

    UIStackView *controls = [[UIStackView alloc] initWithArrangedSubviews:@[
        _shuffleButton, previousButton, _playButton, nextButton, _repeatButton
    ]];
    controls.axis = UILayoutConstraintAxisHorizontal;
    controls.alignment = UIStackViewAlignmentCenter;
    controls.distribution = UIStackViewDistributionEqualSpacing;
    [container addSubview:controls];

    [_shuffleButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [previousButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(38.0);
    }];
    [_playButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(66.0);
    }];
    [nextButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(38.0);
    }];
    [_repeatButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [controls mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(container);
    }];

    _shuffleDot = [self makeActiveIndicatorDot];
    [container addSubview:_shuffleDot];
    [_shuffleDot mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(_shuffleButton);
        make.top.equalTo(_shuffleButton.mas_bottom).offset(2.0);
        make.width.height.mas_equalTo(4.0);
    }];

    _repeatDot = [self makeActiveIndicatorDot];
    [container addSubview:_repeatDot];
    [_repeatDot mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(_repeatButton);
        make.top.equalTo(_repeatButton.mas_bottom).offset(2.0);
        make.width.height.mas_equalTo(4.0);
    }];

    [self updateShuffleEnabled:NO];
    [self updateRepeatMode:SpotifyPlaybackRepeatModeOff];
    return container;
}

- (UIView *)makeActiveIndicatorDot {
    UIView *dot = [[UIView alloc] initWithFrame:CGRectZero];
    dot.backgroundColor = [SpotifyTheme brandGreen];
    dot.layer.cornerRadius = 2.0;
    dot.userInteractionEnabled = NO;
    dot.hidden = YES;
    return dot;
}

- (UIImage *)sliderThumbImageWithDiameter:(CGFloat)diameter {
    CGFloat padding = 3.0;
    CGSize canvasSize = CGSizeMake(diameter + padding * 2.0, diameter + padding * 2.0);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:canvasSize];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cgContext = context.CGContext;
        CGContextSetShadowWithColor(cgContext,
                                    CGSizeMake(0.0, 1.0),
                                    2.5,
                                    [UIColor colorWithWhite:0.0 alpha:0.36].CGColor);
        [[SpotifyTheme primaryText] setFill];
        UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:
            CGRectMake(padding, padding, diameter, diameter)];
        [circle fill];
    }];
}

- (void)triggerLightImpact {
    UIImpactFeedbackGenerator *feedback =
        [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [feedback impactOccurred];
}

- (UIView *)makeBottomActions {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    AVRoutePickerView *routePicker = [[AVRoutePickerView alloc] initWithFrame:CGRectZero];
    routePicker.tintColor = [SpotifyTheme primaryText];
    routePicker.activeTintColor = [SpotifyTheme brandGreen];
    routePicker.prioritizesVideoDevices = NO;
    routePicker.accessibilityLabel = @"选择播放设备";
    _shareButton = [self makeIconButtonWithSymbol:@"square.and.arrow.up"
                                           size:17.0
                                         action:@selector(shareTapped:)];
    _shareButton.accessibilityLabel = @"分享歌曲";
    UIButton *queueButton =
        [self makeIconButtonWithSymbol:@"text.line.last.and.arrowtriangle.forward"
                                  size:18.0
                                action:@selector(queueTapped:)];
    queueButton.accessibilityLabel = @"查看播放队列";

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        routePicker, _shareButton, queueButton
    ]];
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.distribution = UIStackViewDistributionEqualSpacing;
    stack.alignment = UIStackViewAlignmentCenter;
    [container addSubview:stack];

    [routePicker mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [_shareButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [queueButton mas_makeConstraints:^(MASConstraintMaker *make) {
        make.width.height.mas_equalTo(34.0);
    }];
    [stack mas_makeConstraints:^(MASConstraintMaker *make) {
        make.edges.equalTo(container);
    }];
    return container;
}

- (void)updatePlaying:(BOOL)playing {
    [self.playButton setPlaying:playing animated:YES];
}

- (void)updateShuffleEnabled:(BOOL)enabled {
    self.shuffleButton.tintColor =
        enabled ? [SpotifyTheme brandGreen] : [SpotifyTheme secondaryText];
    self.shuffleDot.hidden = !enabled;
    self.shuffleButton.accessibilityValue = enabled ? @"开" : @"关";
}

- (void)updateRepeatMode:(SpotifyPlaybackRepeatMode)repeatMode {
    NSString *symbol =
        repeatMode == SpotifyPlaybackRepeatModeOne ? @"repeat.1" : @"repeat";
    [self.repeatButton setImage:[SpotifyTheme symbolNamed:symbol
                                                     size:17.0
                                                   weight:UIImageSymbolWeightSemibold]
                       forState:UIControlStateNormal];
    self.repeatButton.tintColor =
        repeatMode == SpotifyPlaybackRepeatModeOff
            ? [SpotifyTheme secondaryText]
            : [SpotifyTheme brandGreen];
    self.repeatDot.hidden = (repeatMode == SpotifyPlaybackRepeatModeOff);
    NSString *value = @"关";
    if (repeatMode == SpotifyPlaybackRepeatModeAll) {
        value = @"列表循环";
    } else if (repeatMode == SpotifyPlaybackRepeatModeOne) {
        value = @"单曲循环";
    }
    self.repeatButton.accessibilityValue = value;
}

- (void)updateProgress:(NSTimeInterval)currentTime duration:(NSTimeInterval)duration {
    self.playbackDuration = MAX(1.0, duration);
    if (self.isScrubbing) {
        return;
    }
    currentTime = MIN(MAX(0.0, currentTime), self.playbackDuration);
    CGFloat progress = currentTime / self.playbackDuration;
    self.lastReportedProgress = progress;
    self.progressSlider.value = progress;
    [self updateScrubUIForProgress:progress];
}

- (void)setShareEnabled:(BOOL)enabled {
    self.shareButton.hidden = !enabled;
    self.shareButton.enabled = enabled;
}

- (void)resetScrubbing {
    self.scrubbing = NO;
    self.sliderHandledCurrentTouch = NO;
}

- (NSString *)timestampForSeconds:(NSTimeInterval)seconds {
    NSInteger rounded = (NSInteger)round(seconds);
    return [NSString stringWithFormat:@"%ld:%02ld",
            (long)(rounded / 60),
            (long)(rounded % 60)];
}

- (void)playTapped:(id)sender {
    [self triggerLightImpact];
    if (self.playBlock) self.playBlock();
}

- (void)previousTapped:(id)sender {
    [self triggerLightImpact];
    if (self.previousBlock) self.previousBlock();
}

- (void)nextTapped:(id)sender {
    [self triggerLightImpact];
    if (self.nextBlock) self.nextBlock();
}

- (void)progressChanged:(UISlider *)sender {
    [self updateScrubUIForProgress:sender.value];
    UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, sender);
    if (!self.isScrubbing) {
        [self commitProgress:sender.value];
    }
}

- (void)progressTouchDown:(id)sender {
    self.scrubbing = YES;
    [self updateScrubUIForProgress:self.progressSlider.value];
}

- (void)progressTouchUpInside:(id)sender {
    [self finishScrubbingWithCommit:YES];
}

- (void)progressTouchUpOutside:(id)sender {
    [self finishScrubbingWithCommit:YES];
}

- (void)progressTouchCancel:(id)sender {
    [self finishScrubbingWithCommit:NO];
}

- (void)progressSliderTapped:(UITapGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateEnded) {
        return;
    }
    if (self.isScrubbing || self.sliderHandledCurrentTouch) {
        self.sliderHandledCurrentTouch = NO;
        return;
    }
    CGPoint point = [gesture locationInView:self.progressSlider];
    [self handleProgressTapAtPoint:point];
}

- (void)handleProgressTapAtPoint:(CGPoint)point {
    CGFloat progress = [self.progressSlider progressForPoint:point];
    self.scrubbing = NO;
    self.progressSlider.value = (float)progress;
    [self triggerLightImpact];
    [self updateScrubUIForProgress:progress];
    [self commitProgress:progress];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
       shouldReceiveTouch:(UITouch *)touch {
    if (touch.view != self.progressSlider) {
        return YES;
    }
    CGPoint point = [touch locationInView:self.progressSlider];
    CGRect trackRect = [self.progressSlider trackRectForBounds:self.progressSlider.bounds];
    CGRect thumbRect = [self.progressSlider thumbRectForBounds:self.progressSlider.bounds
                                                     trackRect:trackRect
                                                         value:self.progressSlider.value];
    return !CGRectContainsPoint(CGRectInset(thumbRect, -12.0, -12.0), point);
}

- (void)finishScrubbingWithCommit:(BOOL)shouldCommit {
    if (!self.isScrubbing) {
        return;
    }
    self.scrubbing = NO;
    if (shouldCommit) {
        [self commitProgress:self.progressSlider.value];
    } else {
        self.progressSlider.value = self.lastReportedProgress;
        [self updateScrubUIForProgress:self.lastReportedProgress];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        self.sliderHandledCurrentTouch = NO;
    });
}

- (void)commitProgress:(CGFloat)progress {
    self.lastReportedProgress = progress;
    if (self.progressBlock) {
        self.progressBlock(progress);
    }
}

- (void)updateScrubUIForProgress:(CGFloat)progress {
    progress = MIN(1.0, MAX(0.0, progress));
    NSTimeInterval currentTime = progress * self.playbackDuration;
    NSTimeInterval remaining = MAX(0.0, self.playbackDuration - currentTime);
    self.currentTimeLabel.text = [self timestampForSeconds:currentTime];
    self.remainingTimeLabel.text =
        [NSString stringWithFormat:@"-%@", [self timestampForSeconds:remaining]];
    self.progressSlider.accessibilityValue = [NSString stringWithFormat:
        @"已播放 %@，总时长 %@",
        [self timestampForSeconds:currentTime],
        [self timestampForSeconds:self.playbackDuration]];
}

- (void)shuffleTapped:(UIButton *)sender {
    if (self.shuffleBlock) self.shuffleBlock();
}

- (void)repeatTapped:(UIButton *)sender {
    if (self.repeatBlock) self.repeatBlock();
}

- (void)shareTapped:(id)sender {
    if (self.shareBlock) self.shareBlock();
}

- (void)queueTapped:(id)sender {
    if (self.queueBlock) self.queueBlock();
}

@end
