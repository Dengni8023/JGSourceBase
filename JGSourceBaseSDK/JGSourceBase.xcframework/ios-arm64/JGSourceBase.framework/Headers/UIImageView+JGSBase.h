//
//  UIImageView+JGSBase.h
//  JGSourceBase
//
//  Created by 梅继高 on 2026/12/26.
//  Copyright © 2026 MeiJiGao. All rights reserved.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// 图片加载错误域
FOUNDATION_EXPORT NSErrorDomain const JGSImageLoadErrorDomain;

/// 图片加载错误码
typedef NS_ENUM(NSInteger, JGSImageLoadErrorCode) {
    /// 图片地址无效（仅支持 file / http / https）
    JGSImageLoadErrorInvalidURL = -1,
    /// 图片数据为空或无法解析为图片
    JGSImageLoadErrorInvalidData = -2,
    /// 图片网络请求失败（如 HTTP 非 2xx 状态码）
    JGSImageLoadErrorNetwork = -3,
};

/// 图片加载结果回调，主线程执行
/// @param image 成功时为加载后的图片（GIF 为首帧），失败时为 nil
/// @param error 失败原因，成功时为 nil
typedef void (^JGSImageLoadCompletedBlock)(UIImage * _Nullable image, NSError * _Nullable error);

/// UIImageView 加载未知格式图片：GIF 自动播放动画，普通图片按静态图展示
/// GIF 基于系统 ImageIO 解析帧与帧时长、CADisplayLink 驱动播放，不依赖第三方库；
/// 视图移出窗口时自动暂停，重新加入窗口自动恢复；帧按需解码，缓存上限 16MB；
/// 注意：GIF 播放期间直接设置 image 仍会被下一帧覆盖，切换图片请使用本接口或先调用 jg_stopAnimating
@interface UIImageView (JGSBase)

#pragma mark - Data
/// 加载图片数据：GIF 自动播放动画，其余图片静态展示
/// @param data 图片数据（GIF / PNG / JPEG 等），为空时清空图片并清空动画状态
- (void)jg_setImageWithData:(nullable NSData *)data;

/// 加载图片数据，加载前展示占位图
- (void)jg_setImageWithData:(nullable NSData *)data placeholderImage:(nullable UIImage *)placeholder;

/// 加载图片数据，加载前展示占位图，完成后主线程回调
- (void)jg_setImageWithData:(nullable NSData *)data
           placeholderImage:(nullable UIImage *)placeholder
                  completed:(nullable JGSImageLoadCompletedBlock)completed;

#pragma mark - URL
/// 加载图片 URL：GIF 自动播放动画，其余图片静态展示
/// 支持 file URL 与 http / https URL，异步加载并在主线程回调；
/// 新的加载会取消前一次未完成的 URL 请求，被取消的请求不回调
- (void)jg_setImageWithURL:(nullable NSURL *)url;

/// 加载图片 URL，加载前展示占位图
- (void)jg_setImageWithURL:(nullable NSURL *)url placeholderImage:(nullable UIImage *)placeholder;

/// 加载图片 URL，加载前展示占位图，完成后主线程回调
- (void)jg_setImageWithURL:(nullable NSURL *)url
          placeholderImage:(nullable UIImage *)placeholder
                 completed:(nullable JGSImageLoadCompletedBlock)completed;

#pragma mark - Animated
/// 当前是否正在播放 GIF 动画
@property (nonatomic, assign, readonly, getter=isJGSAnimating) BOOL jgs_animating;

/// 当前图片帧数；GIF 返回实际帧数，普通图片或未设置图片返回 0 或 1
@property (nonatomic, assign, readonly) NSUInteger jgs_frameCount;

/// 开始/恢复播放 GIF 动画（加载 GIF 后自动开始，一般无需手动调用）
- (void)jg_startAnimating;

/// 停止 GIF 动画并停留在当前帧；再次开始动画从头播放
- (void)jg_stopAnimating;

@end

NS_ASSUME_NONNULL_END
