//
//  UIImageView+JGSBase.m
//  JGSourceBase
//
//  Created by 梅继高 on 2026/12/26.
//  Copyright © 2026 MeiJiGao. All rights reserved.
//

#import "UIImageView+JGSBase.h"
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <math.h>

NSErrorDomain const JGSImageLoadErrorDomain = @"com.meijigao.JGSourceBase.ImageLoad";

#pragma mark - Constants

/// 帧延迟缺失或无效时的兜底时长
static NSTimeInterval const JGSImageDefaultFrameDelay = 0.1;
/// 帧延迟下限，低于该值视为编码无效
static NSTimeInterval const JGSImageMinimumFrameDelay = 0.02;
/// 已解码帧缓存上限，避免大 GIF 全量解码导致内存暴涨
static NSUInteger const JGSImageMaxFrameCacheCost = 16 * 1024 * 1024;

static char kJGSImageViewAnimatorKey;
static char kJGSImageURLRequestTokenKey;
static char kJGSImageURLRequestTaskKey;

#pragma mark - Error

static NSError *JGSImageLoadMakeError(JGSImageLoadErrorCode code, NSString * _Nullable message) {
    NSString *desc = message;
    if (desc.length == 0) {
        switch (code) {
            case JGSImageLoadErrorInvalidURL:
                desc = @"无效的图片地址";
                break;
            case JGSImageLoadErrorNetwork:
                desc = @"图片网络请求失败";
                break;
            case JGSImageLoadErrorInvalidData:
            default:
                desc = @"图片数据为空或无法解析";
                break;
        }
    }
    return [NSError errorWithDomain:JGSImageLoadErrorDomain code:code userInfo:@{NSLocalizedDescriptionKey: desc}];
}

#pragma mark - Types

typedef NS_ENUM(NSInteger, JGSImageLoadResult) {
    JGSImageLoadResultInvalid = 0,
    JGSImageLoadResultStatic,
    JGSImageLoadResultAnimated,
};

@class JGSImageViewAnimator;

#pragma mark - DisplayLink Proxy

/// CADisplayLink 弱引用代理，避免强引用动画器导致无法释放
@interface JGSImageViewDisplayLinkProxy : NSObject

@property (nonatomic, weak, nullable) JGSImageViewAnimator *target;

- (void)tick:(CADisplayLink *)displayLink;

@end

#pragma mark - ImageView Animator

/// 图片展示与 GIF 动画管理器：负责图片解析、GIF 帧解码缓存、逐帧播放与生命周期启停
@interface JGSImageViewAnimator : NSObject {
    CGImageSourceRef _imageSource;
}

@property (nonatomic, weak, nullable) UIImageView *imageView;
/// GIF 总帧数
@property (nonatomic, assign) NSUInteger frameCount;
/// 每帧显示时长
@property (nonatomic, copy, nullable) NSArray<NSNumber *> *frameDurations;
/// 一轮播放总时长
@property (nonatomic, assign) NSTimeInterval totalDuration;
/// GIF 循环次数，0 表示无限循环
@property (nonatomic, assign) NSUInteger loopCount;
/// 当前帧索引
@property (nonatomic, assign) NSUInteger currentFrameIndex;
/// 当前一轮动画开始时间
@property (nonatomic, assign) NSTimeInterval animationStartTime;
/// 是否正在播放
@property (nonatomic, assign, getter=isAnimating) BOOL animating;
/// 是否允许随 window 生命周期自动播放/恢复
@property (nonatomic, assign) BOOL autoPlay;
@property (nonatomic, strong, nullable) CADisplayLink *displayLink;
@property (nonatomic, strong, nullable) JGSImageViewDisplayLinkProxy *displayLinkProxy;
/// 当前已解码帧缓存及占用字节数
@property (nonatomic, strong, nullable) NSMutableDictionary<NSNumber *, UIImage *> *frameCache;
@property (nonatomic, strong, nullable) NSMutableArray<NSNumber *> *frameCacheOrder;
@property (nonatomic, assign) NSUInteger frameCacheCost;

- (instancetype)initWithImageView:(UIImageView *)imageView;
- (JGSImageLoadResult)loadImageData:(nullable NSData *)data;
- (void)reset;
- (void)startAnimating;
- (void)stopAnimating;
- (void)viewDidMoveToWindow;
- (void)handleDisplayLink:(CADisplayLink *)displayLink;

@end

@implementation JGSImageViewDisplayLinkProxy

- (void)tick:(CADisplayLink *)displayLink {
    [self.target handleDisplayLink:displayLink];
}

@end

@implementation JGSImageViewAnimator

- (instancetype)initWithImageView:(UIImageView *)imageView {
    self = [super init];
    if (self) {
        _imageView = imageView;
    }
    return self;
}

- (void)dealloc {
    [self stopDisplayLink];
    [self releaseImageSource];
}

#pragma mark - Load

- (JGSImageLoadResult)loadImageData:(nullable NSData *)data {
    [self reset];
    self.autoPlay = YES;

    UIImageView *imageView = self.imageView;
    if (!imageView) {
        return JGSImageLoadResultInvalid;
    }

    if (data.length == 0) {
        imageView.image = nil;
        return JGSImageLoadResultInvalid;
    }

    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)data, (__bridge CFDictionaryRef)@{(__bridge NSString *)kCGImageSourceShouldCache: @NO});
    if (!source) {
        return [self applyStaticImageWithData:data];
    }

    size_t count = CGImageSourceGetCount(source);
    if (count <= 1) {
        // 单帧或无帧数据按普通图片方式处理
        CFRelease(source);
        return [self applyStaticImageWithData:data];
    }

    NSMutableArray<NSNumber *> *durations = [NSMutableArray arrayWithCapacity:count];
    NSTimeInterval totalDuration = 0;
    for (size_t idx = 0; idx < count; idx++) {
        NSTimeInterval duration = [self frameDurationAtIndex:idx source:source];
        [durations addObject:@(duration)];
        totalDuration += duration;
    }

    NSUInteger loopCount = 0;
    CFDictionaryRef propertiesRef = CGImageSourceCopyProperties(source, NULL);
    if (propertiesRef) {
        NSDictionary *properties = (__bridge_transfer NSDictionary *)propertiesRef;
        NSDictionary *gifProperties = properties[(__bridge NSString *)kCGImagePropertyGIFDictionary];
        if ([gifProperties isKindOfClass:NSDictionary.class]) {
            loopCount = [gifProperties[(__bridge NSString *)kCGImagePropertyGIFLoopCount] unsignedIntegerValue];
        }
    }

    _imageSource = source;
    self.frameDurations = durations;
    self.totalDuration = totalDuration;
    self.loopCount = loopCount;
    self.frameCount = count;
    self.currentFrameIndex = 0;

    UIImage *firstFrame = [self frameImageAtIndex:0];
    if (!firstFrame) {
        [self reset];
        return JGSImageLoadResultInvalid;
    }
    imageView.image = firstFrame;
    [self resumeIfNeeded];
    return JGSImageLoadResultAnimated;
}

- (JGSImageLoadResult)applyStaticImageWithData:(NSData *)data {
    UIImage *image = [UIImage imageWithData:data];
    UIImageView *imageView = self.imageView;
    if (!image || !imageView) {
        return JGSImageLoadResultInvalid;
    }
    imageView.image = image;
    return JGSImageLoadResultStatic;
}

#pragma mark - Playback Control

- (void)startAnimating {
    self.autoPlay = YES;
    [self resumeIfNeeded];
}

- (void)stopAnimating {
    self.autoPlay = NO;
    [self stopDisplayLink];
}

- (void)viewDidMoveToWindow {
    if (self.imageView.window) {
        [self resumeIfNeeded];
    } else {
        [self stopDisplayLink];
    }
}

- (void)resumeIfNeeded {
    if (!self.autoPlay || self.frameCount <= 1 || self.totalDuration <= 0) {
        return;
    }
    if (!self.imageView.window) {
        return;
    }
    [self startDisplayLink];
}

- (void)startDisplayLink {
    UIImageView *imageView = self.imageView;
    if (!imageView || self.frameCount <= 1 || self.totalDuration <= 0 || self.animating) {
        return;
    }

    self.animating = YES;
    self.currentFrameIndex = 0;
    UIImage *firstFrame = [self frameImageAtIndex:0];
    if (firstFrame) {
        imageView.image = firstFrame;
    }
    self.animationStartTime = CACurrentMediaTime();

    if (!self.displayLink) {
        JGSImageViewDisplayLinkProxy *proxy = [[JGSImageViewDisplayLinkProxy alloc] init];
        proxy.target = self;
        self.displayLinkProxy = proxy;
        CADisplayLink *displayLink = [CADisplayLink displayLinkWithTarget:proxy selector:@selector(tick:)];

        // 按最短帧间隔限制刷新频率，避免高刷新率屏幕上的无意义回调
        NSTimeInterval minDuration = 0;
        for (NSNumber *duration in self.frameDurations) {
            NSTimeInterval value = duration.doubleValue;
            if (value > 0 && (minDuration <= 0 || value < minDuration)) {
                minDuration = value;
            }
        }
        if (minDuration > 0) {
            displayLink.preferredFramesPerSecond = (NSInteger)MAX(1, ceil(1.0 / minDuration));
        }
        self.displayLink = displayLink;
    }
    [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

- (void)stopDisplayLink {
    [self.displayLink invalidate];
    self.displayLink = nil;
    self.displayLinkProxy = nil;
    self.animating = NO;
}

- (void)handleDisplayLink:(CADisplayLink *)displayLink {
    if (!self.animating || self.frameCount <= 1 || self.totalDuration <= 0) {
        return;
    }

    NSTimeInterval elapsed = CACurrentMediaTime() - self.animationStartTime;
    if (elapsed < 0) {
        elapsed = 0;
    }

    if (self.loopCount > 0) {
        NSTimeInterval maxDuration = self.totalDuration * (NSTimeInterval)self.loopCount;
        if (elapsed >= maxDuration) {
            NSUInteger lastIndex = self.frameCount - 1;
            if (self.currentFrameIndex != lastIndex) {
                [self displayFrameAtIndex:lastIndex];
            }
            [self stopDisplayLink];
            return;
        }
    }

    NSTimeInterval cycleTime = fmod(elapsed, self.totalDuration);
    NSUInteger frameIndex = self.frameDurations.count - 1;
    NSTimeInterval cursor = 0;
    for (NSUInteger idx = 0; idx < self.frameDurations.count; idx++) {
        cursor += self.frameDurations[idx].doubleValue;
        if (cycleTime < cursor) {
            frameIndex = idx;
            break;
        }
    }

    if (frameIndex != self.currentFrameIndex) {
        [self displayFrameAtIndex:frameIndex];
    }
}

- (void)displayFrameAtIndex:(NSUInteger)index {
    UIImageView *imageView = self.imageView;
    if (!imageView) {
        [self stopDisplayLink];
        return;
    }
    UIImage *frame = [self frameImageAtIndex:index];
    if (!frame) {
        return;
    }
    self.currentFrameIndex = index;
    imageView.image = frame;
}

#pragma mark - Frame Decode & Cache

- (nullable UIImage *)frameImageAtIndex:(NSUInteger)index {
    if (!_imageSource || index >= self.frameCount) {
        return nil;
    }

    NSNumber *key = @(index);
    UIImage *cached = self.frameCache[key];
    if (cached) {
        return cached;
    }

    CGImageRef cgImage = CGImageSourceCreateImageAtIndex(_imageSource, index, NULL);
    if (!cgImage) {
        return nil;
    }
    UIImage *image = [UIImage imageWithCGImage:cgImage scale:1.f orientation:UIImageOrientationUp];
    NSUInteger cost = (NSUInteger)CGImageGetBytesPerRow(cgImage) * (NSUInteger)CGImageGetHeight(cgImage);
    CGImageRelease(cgImage);
    if (image) {
        [self cacheFrameImage:image cost:cost forIndex:index];
    }
    return image;
}

- (void)cacheFrameImage:(UIImage *)image cost:(NSUInteger)cost forIndex:(NSUInteger)index {
    if (!image || cost == 0 || cost > JGSImageMaxFrameCacheCost) {
        return;
    }

    NSNumber *key = @(index);
    if (self.frameCache[key]) {
        return;
    }
    while (self.frameCacheOrder.count > 0 && self.frameCacheCost + cost > JGSImageMaxFrameCacheCost) {
        NSNumber *oldestKey = self.frameCacheOrder.firstObject;
        [self.frameCacheOrder removeObjectAtIndex:0];
        UIImage *oldImage = self.frameCache[oldestKey];
        if (oldImage) {
            CGImageRef oldCGImage = oldImage.CGImage;
            NSUInteger oldCost = oldCGImage ? (NSUInteger)CGImageGetBytesPerRow(oldCGImage) * (NSUInteger)CGImageGetHeight(oldCGImage) : 0;
            self.frameCacheCost = self.frameCacheCost >= oldCost ? self.frameCacheCost - oldCost : 0;
        }
        [self.frameCache removeObjectForKey:oldestKey];
    }

    self.frameCache[key] = image;
    [self.frameCacheOrder addObject:key];
    self.frameCacheCost += cost;
}

- (void)purgeFrameCache {
    [self.frameCache removeAllObjects];
    [self.frameCacheOrder removeAllObjects];
    self.frameCacheCost = 0;
}

#pragma mark - Reset

- (void)reset {
    [self stopDisplayLink];
    [self resetAnimatedState];
}

- (void)resetAnimatedState {
    [self releaseImageSource];
    [self purgeFrameCache];
    self.frameDurations = nil;
    self.totalDuration = 0;
    self.loopCount = 0;
    self.currentFrameIndex = 0;
    self.frameCount = 0;
    self.autoPlay = NO;
}

- (void)releaseImageSource {
    if (_imageSource) {
        CFRelease(_imageSource);
        _imageSource = NULL;
    }
}

#pragma mark - Accessor

- (NSMutableDictionary<NSNumber *, UIImage *> *)frameCache {
    if (!_frameCache) {
        _frameCache = [NSMutableDictionary dictionary];
    }
    return _frameCache;
}

- (NSMutableArray<NSNumber *> *)frameCacheOrder {
    if (!_frameCacheOrder) {
        _frameCacheOrder = [NSMutableArray array];
    }
    return _frameCacheOrder;
}

- (NSTimeInterval)frameDurationAtIndex:(size_t)index source:(CGImageSourceRef)source {
    CFDictionaryRef propertiesRef = CGImageSourceCopyPropertiesAtIndex(source, index, NULL);
    if (!propertiesRef) {
        return JGSImageDefaultFrameDelay;
    }
    NSDictionary *properties = (__bridge_transfer NSDictionary *)propertiesRef;
    NSDictionary *gifProperties = properties[(__bridge NSString *)kCGImagePropertyGIFDictionary];
    if (![gifProperties isKindOfClass:NSDictionary.class]) {
        return JGSImageDefaultFrameDelay;
    }

    NSTimeInterval duration = [gifProperties[(__bridge NSString *)kCGImagePropertyGIFUnclampedDelayTime] doubleValue];
    if (duration <= 0) {
        duration = [gifProperties[(__bridge NSString *)kCGImagePropertyGIFDelayTime] doubleValue];
    }
    return duration < JGSImageMinimumFrameDelay ? JGSImageDefaultFrameDelay : duration;
}

@end

#pragma mark - Private Swizzle Declaration

@interface UIImageView (JGSBasePrivate)

- (void)jgs_swizzledDidMoveToWindow;

@end

#pragma mark - UIImageView Category

@implementation UIImageView (JGSBase)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class viewClass = [UIImageView class];
        SEL originalSelector = @selector(didMoveToWindow);
        SEL swizzledSelector = @selector(jgs_swizzledDidMoveToWindow);
        Method originalMethod = class_getInstanceMethod(viewClass, originalSelector);
        Method swizzledMethod = class_getInstanceMethod(viewClass, swizzledSelector);
        if (!originalMethod || !swizzledMethod) {
            return;
        }

        BOOL didAddMethod = class_addMethod(viewClass, originalSelector, method_getImplementation(swizzledMethod), method_getTypeEncoding(swizzledMethod));
        if (didAddMethod) {
            class_replaceMethod(viewClass, swizzledSelector, method_getImplementation(originalMethod), method_getTypeEncoding(originalMethod));
        } else {
            method_exchangeImplementations(originalMethod, swizzledMethod);
        }
    });
}

/// 仅用于自动启停 GIF 动画；对未加载过图片的 UIImageView 无额外开销
- (void)jgs_swizzledDidMoveToWindow {
    [self jgs_swizzledDidMoveToWindow];
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    [animator viewDidMoveToWindow];
}

#pragma mark - Data

- (void)jg_setImageWithData:(nullable NSData *)data {
    [self jg_setImageWithData:data placeholderImage:nil completed:nil];
}

- (void)jg_setImageWithData:(nullable NSData *)data placeholderImage:(nullable UIImage *)placeholder {
    [self jg_setImageWithData:data placeholderImage:placeholder completed:nil];
}

- (void)jg_setImageWithData:(nullable NSData *)data
           placeholderImage:(nullable UIImage *)placeholder
                  completed:(nullable JGSImageLoadCompletedBlock)completed {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self jg_setImageWithData:data placeholderImage:placeholder completed:completed];
        });
        return;
    }

    [self jgs_cancelURLRequest];
    if (placeholder) {
        self.image = placeholder;
    }
    [self jgs_applyImageData:data placeholderImage:placeholder completed:completed];
}

#pragma mark - URL

- (void)jg_setImageWithURL:(nullable NSURL *)url {
    [self jg_setImageWithURL:url placeholderImage:nil completed:nil];
}

- (void)jg_setImageWithURL:(nullable NSURL *)url placeholderImage:(nullable UIImage *)placeholder {
    [self jg_setImageWithURL:url placeholderImage:placeholder completed:nil];
}

- (void)jg_setImageWithURL:(nullable NSURL *)url
          placeholderImage:(nullable UIImage *)placeholder
                 completed:(nullable JGSImageLoadCompletedBlock)completed {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self jg_setImageWithURL:url placeholderImage:placeholder completed:completed];
        });
        return;
    }

    [self jgs_cancelURLRequest];
    [self jgs_discardAnimator];
    if (placeholder) {
        self.image = placeholder;
    }

    if (!url) {
        self.image = placeholder;
        [self jgs_invokeCompleted:completed image:nil error:JGSImageLoadMakeError(JGSImageLoadErrorInvalidURL, nil)];
        return;
    }

    BOOL isFileURL = url.isFileURL;
    NSString *scheme = url.scheme.lowercaseString;
    BOOL isHTTP = [scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"];
    if (!isFileURL && !isHTTP) {
        self.image = placeholder;
        [self jgs_invokeCompleted:completed image:nil error:JGSImageLoadMakeError(JGSImageLoadErrorInvalidURL, nil)];
        return;
    }

    // 请求标识：用于丢弃已被新请求覆盖或取消的回调
    NSObject *token = [[NSObject alloc] init];
    objc_setAssociatedObject(self, &kJGSImageURLRequestTokenKey, token, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    __weak typeof(self) weakSelf = self;
    void (^finish)(NSData * _Nullable, NSError * _Nullable) = ^(NSData * _Nullable data, NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            typeof(self) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (objc_getAssociatedObject(strongSelf, &kJGSImageURLRequestTokenKey) != token) {
                return;
            }
            objc_setAssociatedObject(strongSelf, &kJGSImageURLRequestTokenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(strongSelf, &kJGSImageURLRequestTaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

            if (error || data.length == 0) {
                NSError *finalError = error ?: JGSImageLoadMakeError(JGSImageLoadErrorInvalidData, nil);
                [strongSelf jgs_invokeCompleted:completed image:nil error:finalError];
                return;
            }
            [strongSelf jgs_applyImageData:data placeholderImage:placeholder completed:completed];
        });
    };

    if (isFileURL) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            NSError *readError = nil;
            NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:&readError];
            finish(data, readError);
        });
    } else {
        NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error) {
            NSError *finalError = error;
            if (!finalError && [response isKindOfClass:NSHTTPURLResponse.class]) {
                NSInteger statusCode = ((NSHTTPURLResponse *)response).statusCode;
                if (statusCode < 200 || statusCode >= 300) {
                    finalError = JGSImageLoadMakeError(JGSImageLoadErrorNetwork, [NSString stringWithFormat:@"HTTP 状态码异常：%ld", (long)statusCode]);
                }
            }
            finish(data, finalError);
        }];
        objc_setAssociatedObject(self, &kJGSImageURLRequestTaskKey, task, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [task resume];
    }
}

#pragma mark - Animated

- (BOOL)isJGSAnimating {
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    return animator.isAnimating;
}

- (NSUInteger)jgs_frameCount {
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    if (animator) {
        return animator.frameCount;
    }
    return self.image ? 1 : 0;
}

- (void)jg_startAnimating {
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    [animator startAnimating];
}

- (void)jg_stopAnimating {
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    [animator stopAnimating];
}

#pragma mark - Apply Data

- (void)jgs_applyImageData:(nullable NSData *)data
          placeholderImage:(nullable UIImage *)placeholder
                 completed:(nullable JGSImageLoadCompletedBlock)completed {
    [self jgs_discardAnimator];

    if (data.length == 0) {
        self.image = placeholder;
        [self jgs_invokeCompleted:completed image:nil error:JGSImageLoadMakeError(JGSImageLoadErrorInvalidData, nil)];
        return;
    }

    JGSImageViewAnimator *animator = [[JGSImageViewAnimator alloc] initWithImageView:self];
    JGSImageLoadResult result = [animator loadImageData:data];
    switch (result) {
        case JGSImageLoadResultAnimated: {
            objc_setAssociatedObject(self, &kJGSImageViewAnimatorKey, animator, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [self jgs_invokeCompleted:completed image:self.image error:nil];
        }
            break;

        case JGSImageLoadResultStatic: {
            // 静态图无需保留动画器，图片已由动画器设置
            [self jgs_invokeCompleted:completed image:self.image error:nil];
        }
            break;

        case JGSImageLoadResultInvalid:
        default: {
            self.image = placeholder;
            [self jgs_invokeCompleted:completed image:nil error:JGSImageLoadMakeError(JGSImageLoadErrorInvalidData, nil)];
        }
            break;
    }
}

#pragma mark - Helper

- (void)jgs_discardAnimator {
    JGSImageViewAnimator *animator = objc_getAssociatedObject(self, &kJGSImageViewAnimatorKey);
    if (!animator) {
        return;
    }
    objc_setAssociatedObject(self, &kJGSImageViewAnimatorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [animator reset];
}

- (void)jgs_cancelURLRequest {
    NSURLSessionDataTask *task = objc_getAssociatedObject(self, &kJGSImageURLRequestTaskKey);
    if (task) {
        [task cancel];
        objc_setAssociatedObject(self, &kJGSImageURLRequestTaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(self, &kJGSImageURLRequestTokenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)jgs_invokeCompleted:(nullable JGSImageLoadCompletedBlock)completed image:(nullable UIImage *)image error:(nullable NSError *)error {
    if (completed) {
        completed(image, error);
    }
}

@end
