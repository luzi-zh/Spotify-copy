//
//  SpotifyToastPresenter.m
//  Spotify
//

#import "SpotifyToastPresenter.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

static UIView *SpotifyActiveToastView;

@implementation SpotifyToastPresenter

+ (void)showMessage:(NSString *)message
             inView:(UIView *)view
             anchor:(UIView *)anchor {
    if (message.length == 0) {
        return;
    }
    [SpotifyActiveToastView removeFromSuperview];

    UIView *toast = [[UIView alloc] initWithFrame:CGRectZero];
    toast.backgroundColor = [SpotifyTheme elevatedSurface];
    toast.layer.cornerRadius = 18.0;
    toast.layer.borderColor =
        [[SpotifyTheme separator] resolvedColorWithTraitCollection:view.traitCollection].CGColor;
    toast.layer.borderWidth = 1.0;
    toast.layer.shadowColor = UIColor.blackColor.CGColor;
    toast.layer.shadowOpacity = 0.22;
    toast.layer.shadowRadius = 12.0;
    toast.layer.shadowOffset = CGSizeMake(0.0, 6.0);
    [view addSubview:toast];
    SpotifyActiveToastView = toast;

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = message;
    label.textColor = [SpotifyTheme primaryText];
    label.font = [SpotifyTheme fontOfSize:12.0 weight:UIFontWeightSemibold];
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 1;
    [toast addSubview:label];

    [toast mas_makeConstraints:^(MASConstraintMaker *make) {
        make.centerX.equalTo(view);
        make.bottom.equalTo(anchor.mas_top).offset(-11.0);
        make.height.mas_equalTo(36.0);
        make.width.mas_lessThanOrEqualTo(view.mas_width).offset(-48.0);
        make.width.mas_greaterThanOrEqualTo(132.0);
    }];
    [label mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(toast).offset(16.0);
        make.right.equalTo(toast).offset(-16.0);
        make.top.bottom.equalTo(toast);
    }];

    toast.alpha = 0.0;
    toast.transform = CGAffineTransformMakeTranslation(0.0, 7.0);
    [UIView animateWithDuration:0.2
                          delay:0.0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        toast.alpha = 1.0;
        toast.transform = CGAffineTransformIdentity;
    } completion:nil];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.8 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (SpotifyActiveToastView != toast) {
            return;
        }
        [UIView animateWithDuration:0.22 animations:^{
            toast.alpha = 0.0;
            toast.transform = CGAffineTransformMakeTranslation(0.0, 5.0);
        } completion:^(BOOL finished) {
            [toast removeFromSuperview];
            if (SpotifyActiveToastView == toast) {
                SpotifyActiveToastView = nil;
            }
        }];
    });
}

@end
