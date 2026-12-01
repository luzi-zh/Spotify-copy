//
//  SpotifyLogoView.m
//  Spotify
//

#import "SpotifyLogoView.h"
#import "SpotifyTheme.h"

@implementation SpotifyLogoView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.userInteractionEnabled = NO;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGFloat side = MIN(CGRectGetWidth(rect), CGRectGetHeight(rect));
    CGRect circleRect = CGRectMake((CGRectGetWidth(rect) - side) / 2.0,
                                   (CGRectGetHeight(rect) - side) / 2.0,
                                   side,
                                   side);

    UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:circleRect];
    [[SpotifyTheme brandGreen] setFill];
    [circle fill];

    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    [circle addClip];

    UIColor *lineColor = [UIColor colorWithRed:0.025 green:0.025 blue:0.025 alpha:1.0];
    [lineColor setStroke];

    CGFloat lineWidth = side * 0.085;
    CGFloat left = CGRectGetMinX(circleRect) + side * 0.13;
    CGFloat right = CGRectGetMaxX(circleRect) - side * 0.13;
    CGFloat top = CGRectGetMinY(circleRect);

    UIBezierPath *topArc = [UIBezierPath bezierPath];
    topArc.lineWidth = lineWidth;
    topArc.lineCapStyle = kCGLineCapRound;
    [topArc moveToPoint:CGPointMake(left, top + side * 0.36)];
    [topArc addQuadCurveToPoint:CGPointMake(right, top + side * 0.33)
                  controlPoint:CGPointMake(CGRectGetMidX(circleRect), top + side * 0.23)];
    [topArc stroke];

    UIBezierPath *middleArc = [UIBezierPath bezierPath];
    middleArc.lineWidth = lineWidth;
    middleArc.lineCapStyle = kCGLineCapRound;
    [middleArc moveToPoint:CGPointMake(left + side * 0.03, top + side * 0.51)];
    [middleArc addQuadCurveToPoint:CGPointMake(right - side * 0.02, top + side * 0.48)
                     controlPoint:CGPointMake(CGRectGetMidX(circleRect), top + side * 0.39)];
    [middleArc stroke];

    UIBezierPath *bottomArc = [UIBezierPath bezierPath];
    bottomArc.lineWidth = lineWidth;
    bottomArc.lineCapStyle = kCGLineCapRound;
    [bottomArc moveToPoint:CGPointMake(left + side * 0.07, top + side * 0.66)];
    [bottomArc addQuadCurveToPoint:CGPointMake(right - side * 0.05, top + side * 0.64)
                     controlPoint:CGPointMake(CGRectGetMidX(circleRect), top + side * 0.56)];
    [bottomArc stroke];

    CGContextRestoreGState(context);
}

@end
