//
//  SpotifyAPIError.m
//  Spotify
//

#import "SpotifyAPIError.h"
#import "SpotifyJSON.h"

NSErrorDomain const SpotifyAPIErrorDomain = @"SpotifyAPIErrorDomain";
NSErrorUserInfoKey const SpotifyAPIErrorKindUserInfoKey = @"SpotifyAPIErrorKind";
NSErrorUserInfoKey const SpotifyAPIErrorHTTPStatusCodeUserInfoKey = @"SpotifyAPIErrorHTTPStatusCode";
NSErrorUserInfoKey const SpotifyAPIErrorBusinessCodeUserInfoKey = @"SpotifyAPIErrorBusinessCode";
NSNotificationName const SpotifyAPISessionExpiredNotification = @"SpotifyAPISessionExpiredNotification";

@implementation SpotifyAPIError

+ (NSError *)networkErrorFromUnderlyingError:(NSError *)underlyingError {
    if ([underlyingError.domain isEqualToString:NSURLErrorDomain] &&
        underlyingError.code == NSURLErrorCancelled) {
        return [self cancelledError];
    }

    NSString *message = @"网络异常，请稍后重试";
    if ([underlyingError.domain isEqualToString:NSURLErrorDomain]) {
        switch (underlyingError.code) {
            case NSURLErrorNotConnectedToInternet:
            case NSURLErrorDataNotAllowed:
            case NSURLErrorNetworkConnectionLost:
            case NSURLErrorInternationalRoamingOff:
                message = @"当前无网络连接，请检查网络后重试";
                break;
            case NSURLErrorTimedOut:
                message = @"网络请求超时，请稍后重试";
                break;
            case NSURLErrorCannotConnectToHost:
            case NSURLErrorCannotFindHost:
            case NSURLErrorDNSLookupFailed:
                message = @"无法连接到音乐服务，请确认服务已启动";
                break;
            case NSURLErrorSecureConnectionFailed:
            case NSURLErrorServerCertificateUntrusted:
            case NSURLErrorServerCertificateHasBadDate:
                message = @"安全连接失败，请检查网络环境";
                break;
            default:
                break;
        }
    }

    NSMutableDictionary<NSErrorUserInfoKey, id> *userInfo = [NSMutableDictionary dictionary];
    userInfo[NSLocalizedDescriptionKey] = message;
    userInfo[SpotifyAPIErrorKindUserInfoKey] = @(SpotifyAPIErrorKindNetwork);
    if (underlyingError != nil) {
        userInfo[NSUnderlyingErrorKey] = underlyingError;
    }
    return [NSError errorWithDomain:SpotifyAPIErrorDomain
                               code:underlyingError ? underlyingError.code : -1009
                           userInfo:userInfo];
}

+ (NSError *)httpErrorWithStatusCode:(NSInteger)statusCode
                             payload:(NSDictionary<NSString *, id> *)payload {
    NSString *extractedMessage = nil;
    NSInteger businessCode = [self businessErrorCodeFromPayload:payload
                                                        message:&extractedMessage];
    if (businessCode != 0) {
        return [self businessErrorWithCode:businessCode
                                   message:extractedMessage
                            httpStatusCode:statusCode];
    }

    NSString *message = extractedMessage;
    if (message.length == 0) {
        if (statusCode == 401 || statusCode == 301) {
            message = @"登录状态已过期，请重新登录";
        } else if (statusCode == 403) {
            message = @"受版权或权限限制，暂时无法访问";
        } else if (statusCode == 404) {
            message = @"请求的内容不存在或已下架";
        } else if (statusCode == 429) {
            message = @"请求过于频繁，请稍后再试";
        } else if (statusCode >= 500) {
            message = @"音乐服务暂时不可用，请稍后重试";
        } else {
            message = [NSString stringWithFormat:@"服务请求失败（HTTP %ld）", (long)statusCode];
        }
    }

    NSDictionary<NSErrorUserInfoKey, id> *userInfo = @{
        NSLocalizedDescriptionKey : message,
        SpotifyAPIErrorKindUserInfoKey : @(SpotifyAPIErrorKindHTTP),
        SpotifyAPIErrorHTTPStatusCodeUserInfoKey : @(statusCode)
    };
    return [NSError errorWithDomain:SpotifyAPIErrorDomain
                               code:statusCode
                           userInfo:userInfo];
}

+ (NSError *)businessErrorWithCode:(NSInteger)businessCode
                           message:(NSString *)message
                    httpStatusCode:(NSInteger)httpStatusCode {
    NSString *resolvedMessage = [self friendlyMessageForBusinessCode:businessCode
                                                         rawMessage:message];
    NSMutableDictionary<NSErrorUserInfoKey, id> *userInfo = [NSMutableDictionary dictionary];
    userInfo[NSLocalizedDescriptionKey] = resolvedMessage;
    userInfo[SpotifyAPIErrorKindUserInfoKey] = @(SpotifyAPIErrorKindBusiness);
    userInfo[SpotifyAPIErrorBusinessCodeUserInfoKey] = @(businessCode);
    if (httpStatusCode > 0) {
        userInfo[SpotifyAPIErrorHTTPStatusCodeUserInfoKey] = @(httpStatusCode);
    }
    return [NSError errorWithDomain:SpotifyAPIErrorDomain
                               code:businessCode
                           userInfo:userInfo];
}

+ (NSError *)parsingErrorWithMessage:(NSString *)message
                     underlyingError:(NSError *)underlyingError {
    NSMutableDictionary<NSErrorUserInfoKey, id> *userInfo = [NSMutableDictionary dictionary];
    userInfo[NSLocalizedDescriptionKey] =
        message.length > 0 ? message : @"服务返回数据格式异常，请稍后重试";
    userInfo[SpotifyAPIErrorKindUserInfoKey] = @(SpotifyAPIErrorKindParsing);
    if (underlyingError != nil) {
        userInfo[NSUnderlyingErrorKey] = underlyingError;
    }
    return [NSError errorWithDomain:SpotifyAPIErrorDomain
                               code:-4
                           userInfo:userInfo];
}

+ (NSError *)cancelledError {
    return [NSError errorWithDomain:SpotifyAPIErrorDomain
                               code:NSURLErrorCancelled
                           userInfo:@{
                               NSLocalizedDescriptionKey : @"请求已取消",
                               SpotifyAPIErrorKindUserInfoKey : @(SpotifyAPIErrorKindCancelled)
                           }];
}

+ (SpotifyAPIErrorKind)kindForError:(NSError *)error {
    if (error == nil) {
        return 0;
    }
    NSNumber *kindValue = error.userInfo[SpotifyAPIErrorKindUserInfoKey];
    if ([kindValue isKindOfClass:[NSNumber class]]) {
        return (SpotifyAPIErrorKind)kindValue.integerValue;
    }
    if ([error.domain isEqualToString:NSURLErrorDomain]) {
        if (error.code == NSURLErrorCancelled) {
            return SpotifyAPIErrorKindCancelled;
        }
        return SpotifyAPIErrorKindNetwork;
    }
    return SpotifyAPIErrorKindBusiness;
}

+ (BOOL)isCancelledError:(NSError *)error {
    if (error == nil) {
        return NO;
    }
    if ([self kindForError:error] == SpotifyAPIErrorKindCancelled) {
        return YES;
    }
    return [error.domain isEqualToString:NSURLErrorDomain] &&
           error.code == NSURLErrorCancelled;
}

+ (BOOL)isSessionExpiredError:(NSError *)error {
    if (error == nil) {
        return NO;
    }
    NSNumber *businessCode = error.userInfo[SpotifyAPIErrorBusinessCodeUserInfoKey];
    if ([businessCode isKindOfClass:[NSNumber class]] && businessCode.integerValue == 301) {
        return YES;
    }
    NSNumber *httpStatus = error.userInfo[SpotifyAPIErrorHTTPStatusCodeUserInfoKey];
    if ([httpStatus isKindOfClass:[NSNumber class]] &&
        (httpStatus.integerValue == 301 || httpStatus.integerValue == 401)) {
        return YES;
    }
    return [error.domain isEqualToString:SpotifyAPIErrorDomain] && error.code == 301;
}

+ (NSInteger)businessErrorCodeFromPayload:(NSDictionary<NSString *, id> *)payload
                                  message:(NSString * _Nullable * _Nullable)outMessage {
    if (![payload isKindOfClass:[NSDictionary class]]) {
        return 0;
    }

    NSDictionary<NSString *, id> *body = [SpotifyJSON dictionaryForKey:@"body" inDictionary:payload];
    NSNumber *bodyCode = [SpotifyJSON numberForKey:@"code" inDictionary:body];
    NSNumber *topCode = [SpotifyJSON numberForKey:@"code" inDictionary:payload];

    NSString *bodyMessage = [self messageFromDictionary:body];
    NSString *topMessage = [self messageFromDictionary:payload];

    if (bodyCode != nil && bodyCode.integerValue != 200) {
        if (outMessage != NULL) {
            *outMessage = bodyMessage.length > 0 ? bodyMessage : topMessage;
        }
        return bodyCode.integerValue;
    }

    if (topCode != nil && topCode.integerValue != 200) {
        if (outMessage != NULL) {
            *outMessage = topMessage.length > 0 ? topMessage : bodyMessage;
        }
        return topCode.integerValue;
    }

    if (outMessage != NULL) {
        *outMessage = bodyMessage.length > 0 ? bodyMessage : topMessage;
    }
    return 0;
}

+ (nullable NSString *)messageFromDictionary:(nullable NSDictionary<NSString *, id> *)dictionary {
    if (dictionary == nil) {
        return nil;
    }
    NSString *message = [SpotifyJSON stringForKey:@"message" inDictionary:dictionary];
    if (message.length > 0) {
        return message;
    }
    NSString *msg = [SpotifyJSON stringForKey:@"msg" inDictionary:dictionary];
    return msg.length > 0 ? msg : nil;
}

+ (NSString *)friendlyMessageForBusinessCode:(NSInteger)businessCode
                                  rawMessage:(nullable NSString *)rawMessage {
    switch (businessCode) {
        case 301:
            return @"登录状态已过期，请重新登录";
        case -462:
            return @"网易短信触发安全验证，请稍后再试";
        case -110:
        case 403:
            return @"受版权或地区限制，暂时无法访问";
        case 405:
        case 406:
            return rawMessage.length > 0 ? rawMessage : @"操作过于频繁，请稍后再试";
        default:
            break;
    }
    if (rawMessage.length > 0) {
        return rawMessage;
    }
    return [NSString stringWithFormat:@"服务返回错误（%ld）", (long)businessCode];
}

@end
