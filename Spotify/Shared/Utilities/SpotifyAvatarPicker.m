//
//  SpotifyAvatarPicker.m
//  Spotify
//

#import "SpotifyAvatarPicker.h"
@import PhotosUI;
@import UniformTypeIdentifiers;

@interface SpotifyAvatarPicker () <
    PHPickerViewControllerDelegate,
    UIImagePickerControllerDelegate,
    UINavigationControllerDelegate>

@property (nonatomic, weak, nullable) UIViewController *presentingController;
@property (nonatomic, copy, nullable) void (^completionBlock)(
    UIImage * _Nullable selectedImage, BOOL didRemove);

@end

@implementation SpotifyAvatarPicker

- (void)presentFromViewController:(UIViewController *)viewController
                hasCustomAvatar:(BOOL)hasCustomAvatar
                     completion:(void (^)(UIImage * _Nullable selectedImage,
                                          BOOL didRemove))completion {
    if (viewController == nil || completion == nil) {
        return;
    }
    self.presentingController = viewController;
    self.completionBlock = completion;

    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"更换头像"
                                           message:nil
                                    preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"从相册选择"
                                             style:UIAlertActionStyleDefault
                                           handler:^(UIAlertAction *action) {
        [weakSelf presentPhotoLibraryPicker];
    }]];

    if ([UIImagePickerController
            isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"拍照"
                                                 style:UIAlertActionStyleDefault
                                               handler:^(UIAlertAction *action) {
            [weakSelf presentCameraPicker];
        }]];
    }

    if (hasCustomAvatar) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"恢复默认头像"
                                                 style:UIAlertActionStyleDestructive
                                               handler:^(UIAlertAction *action) {
            [weakSelf completeWithImage:nil didRemove:YES];
        }]];
    }

    [sheet addAction:[UIAlertAction actionWithTitle:@"取消"
                                             style:UIAlertActionStyleCancel
                                           handler:^(UIAlertAction *action) {
        weakSelf.completionBlock = nil;
    }]];

    sheet.popoverPresentationController.sourceView = viewController.view;
    sheet.popoverPresentationController.sourceRect =
        CGRectMake(CGRectGetMidX(viewController.view.bounds),
                   CGRectGetMidY(viewController.view.bounds),
                   1.0,
                   1.0);
    [viewController presentViewController:sheet animated:YES completion:nil];
}

- (void)presentPhotoLibraryPicker {
    UIViewController *presenter = self.presentingController;
    if (presenter == nil) {
        self.completionBlock = nil;
        return;
    }
    PHPickerConfiguration *configuration = [[PHPickerConfiguration alloc] init];
    configuration.selectionLimit = 1;
    configuration.filter = [PHPickerFilter imagesFilter];

    PHPickerViewController *picker =
        [[PHPickerViewController alloc] initWithConfiguration:configuration];
    picker.delegate = self;
    [presenter presentViewController:picker animated:YES completion:nil];
}

- (void)presentCameraPicker {
    UIViewController *presenter = self.presentingController;
    if (presenter == nil ||
        ![UIImagePickerController
            isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
        self.completionBlock = nil;
        return;
    }
    UIImagePickerController *picker = [[UIImagePickerController alloc] init];
    picker.sourceType = UIImagePickerControllerSourceTypeCamera;
    picker.allowsEditing = YES;
    picker.delegate = self;
    [presenter presentViewController:picker animated:YES completion:nil];
}

- (void)completeWithImage:(nullable UIImage *)image didRemove:(BOOL)didRemove {
    void (^completion)(UIImage * _Nullable, BOOL) = self.completionBlock;
    self.completionBlock = nil;
    if (!completion) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        completion(image, didRemove);
    });
}

#pragma mark - PHPickerViewControllerDelegate

- (void)picker:(PHPickerViewController *)picker
    didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    PHPickerResult *firstResult = results.firstObject;
    if (firstResult == nil) {
        self.completionBlock = nil;
        return;
    }

    NSItemProvider *provider = firstResult.itemProvider;
    __weak typeof(self) weakSelf = self;
    if ([provider canLoadObjectOfClass:[UIImage class]]) {
        [provider loadObjectOfClass:[UIImage class]
                  completionHandler:^(id<NSItemProviderReading> object,
                                      NSError *error) {
            UIImage *image =
                [object isKindOfClass:[UIImage class]] ? (UIImage *)object : nil;
            if (image != nil) {
                [weakSelf completeWithImage:image didRemove:NO];
                return;
            }
            [weakSelf loadFallbackImageDataFromProvider:provider];
        }];
        return;
    }
    [self loadFallbackImageDataFromProvider:provider];
}

- (void)loadFallbackImageDataFromProvider:(NSItemProvider *)provider {
    __weak typeof(self) weakSelf = self;
    [provider loadDataRepresentationForTypeIdentifier:UTTypeImage.identifier
                                  completionHandler:^(NSData *data, NSError *error) {
        UIImage *image = data.length > 0 ? [UIImage imageWithData:data] : nil;
        if (image != nil) {
            [weakSelf completeWithImage:image didRemove:NO];
        } else {
            weakSelf.completionBlock = nil;
        }
    }];
}

#pragma mark - UIImagePickerControllerDelegate

- (void)imagePickerController:(UIImagePickerController *)picker
    didFinishPickingMediaWithInfo:(NSDictionary<UIImagePickerControllerInfoKey, id> *)info {
    [picker dismissViewControllerAnimated:YES completion:nil];
    UIImage *image = info[UIImagePickerControllerEditedImage]
        ?: info[UIImagePickerControllerOriginalImage];
    if (image != nil) {
        [self completeWithImage:image didRemove:NO];
    } else {
        self.completionBlock = nil;
    }
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
    [picker dismissViewControllerAnimated:YES completion:nil];
    self.completionBlock = nil;
}

@end
