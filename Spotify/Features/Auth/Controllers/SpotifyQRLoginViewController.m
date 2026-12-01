//
//  SpotifyQRLoginViewController.m
//  Spotify
//

#import "SpotifyQRLoginViewController.h"
#import "SpotifyAuthResult.h"
#import "SpotifyAuthService.h"
#import "SpotifyQRLoginView.h"
#import "SpotifyTheme.h"

@interface SpotifyQRLoginViewController ()

@property (nonatomic, copy) void (^completionBlock)(SpotifyAuthResult *result);
@property (nonatomic, strong) SpotifyQRLoginView *contentView;
@property (nonatomic, strong) SpotifyAuthService *authService;
@property (nonatomic, strong, nullable) NSTimer *pollTimer;
@property (nonatomic, copy, nullable) NSString *qrKey;
@property (nonatomic, assign) BOOL checkingStatus;
@property (nonatomic, assign) BOOL completed;
@property (nonatomic, assign) NSInteger pollCount;

@end

@implementation SpotifyQRLoginViewController

- (instancetype)initWithCompletion:(void (^)(SpotifyAuthResult *))completion {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _completionBlock = [completion copy];
        _authService = [[SpotifyAuthService alloc] init];
        self.modalPresentationStyle = UIModalPresentationPageSheet;
    }
    return self;
}

- (void)loadView {
    self.contentView = [[SpotifyQRLoginView alloc] initWithFrame:CGRectZero];
    self.view = self.contentView;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    __weak typeof(self) weakSelf = self;
    self.contentView.closeBlock = ^{
        [weakSelf cancel];
    };
    self.contentView.retryBlock = ^{
        [weakSelf requestQRCode];
    };
    [self requestQRCode];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    [self.authService cancel];
}

- (void)dealloc {
    [self.pollTimer invalidate];
    [self.authService cancel];
}

- (void)requestQRCode {
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    self.qrKey = nil;
    self.checkingStatus = NO;
    self.pollCount = 0;
    [self.contentView showRetryButton:NO];
    [self.contentView setQRCodeImageData:nil];
    [self.contentView setStatusText:@"正在生成登录二维码…"];
    [self.contentView setLoading:YES];

    __weak typeof(self) weakSelf = self;
    [self.authService requestQRCodeWithCompletion:^(NSString *key,
                                                    NSData *imageData,
                                                    NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        [self.contentView setLoading:NO];
        if (error || key.length == 0 || imageData.length == 0) {
            [self.contentView setStatusText:
                error.localizedDescription ?: @"二维码生成失败，请重试"];
            [self.contentView showRetryButton:YES];
            return;
        }
        self.qrKey = key;
        [self.contentView setQRCodeImageData:imageData];
        [self.contentView setStatusText:@"请使用网易云音乐 App 扫码"];
        [self startPolling];
    }];
}

- (void)startPolling {
    [self.pollTimer invalidate];
    __weak typeof(self) weakSelf = self;
    self.pollTimer =
        [NSTimer scheduledTimerWithTimeInterval:2.0
                                        repeats:YES
                                          block:^(NSTimer *timer) {
        [weakSelf checkQRCodeStatus];
    }];
}

- (void)checkQRCodeStatus {
    if (self.checkingStatus || self.qrKey.length == 0 || self.completed) {
        return;
    }
    self.pollCount++;
    if (self.pollCount > 150) {
        [self.pollTimer invalidate];
        [self.contentView setStatusText:@"二维码已过期，请刷新后重新扫码"];
        [self.contentView showRetryButton:YES];
        return;
    }
    self.checkingStatus = YES;
    __weak typeof(self) weakSelf = self;
    [self.authService checkQRCodeWithKey:self.qrKey
                              completion:^(NSInteger status,
                                           SpotifyAuthResult *result,
                                           NSError *error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }
        self.checkingStatus = NO;
        if (error) {
            [self.contentView setStatusText:error.localizedDescription];
            return;
        }
        switch (status) {
            case 800:
                [self.pollTimer invalidate];
                [self.contentView setStatusText:@"二维码已过期，请刷新后重新扫码"];
                [self.contentView showRetryButton:YES];
                break;
            case 802:
                [self.contentView setStatusText:@"已扫码，请在手机上确认登录"];
                break;
            case 803:
                [self finishWithResult:result];
                break;
            case 801:
            default:
                [self.contentView setStatusText:@"请使用网易云音乐 App 扫码"];
                break;
        }
    }];
}

- (void)finishWithResult:(SpotifyAuthResult *)result {
    if (!result || self.completed) {
        return;
    }
    self.completed = YES;
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    [self.contentView setStatusText:@"登录成功"];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (weakSelf.completionBlock) {
            weakSelf.completionBlock(result);
        }
    });
}

- (void)cancel {
    if (self.completed) {
        return;
    }
    self.completed = YES;
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    [self.authService cancel];
    if (self.completionBlock) {
        self.completionBlock(nil);
    }
}

@end
