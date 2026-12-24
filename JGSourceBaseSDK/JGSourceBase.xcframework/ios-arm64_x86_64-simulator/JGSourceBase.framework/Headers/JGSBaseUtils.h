//
//  JGSBaseUtils.h
//  JGSourceBase
//
//  Created by 梅继高 on 2022/2/10.
//  Copyright © 2022 MeiJiGao. All rights reserved.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 重用标识符
#pragma mark - 重用
#define JGSReuseIdentifier(Class)  [NSStringFromClass([self class]) stringByAppendingFormat:@"_%@", NSStringFromClass([Class class])] // 根据类名生成重用标识符

// 常用宏定义
#pragma mark - 常用宏定义
#define JGSEmptyString2Nil(object) (object == nil || ([object isKindOfClass:NSString.class] && object.length == 0) ? nil : object) // 将空字符串转换为nil
#define JGSNil2EmptyString(object) (object == nil ? @"" : object) // 将nil转换为空字符串
#define JGSNull2Nil(object)        ([object isKindOfClass:NSNull.class] ? nil : object) // 将NSNull对象转换为nil

// 设备相关宏定义
#pragma mark - 设备相关宏定义
#define JGSIsPadDevice     ([[[UIDevice currentDevice] model] rangeOfString:@"iPad"].length > 0) // 判断是否为iPad设备
#define JGSIsPadUI         ([[UIDevice currentDevice] userInterfaceIdiom] == UIUserInterfaceIdiomPad) // 判断是否为iPad界面
#define JGSDeviceScale     JGSDisplayScale() // 获取当前窗口所在屏幕的分辨率倍数
#define JGSMinimumPoint    (1.f / JGSDeviceScale) // 计算最小显示点单位

// 多场景、折叠设备兼容
#pragma mark - 多场景、折叠设备兼容
/// 当前活跃场景的KeyWindow
/// iOS 13 之后应用可能处于多场景状态，折叠设备（iPhone Duo）折叠/展开时窗口与屏幕尺寸均会变化，
/// [UIApplication sharedApplication].keyWindow 在此时可能为空或指向非当前场景窗口，统一使用该方法获取
/// 查找优先级：前台 Scene（Active 优先，其次 Inactive）的可见 KeyWindow → 前台 Scene 可见 normal 层窗口 →
/// 所有 Scene 可见 KeyWindow → 所有 Scene 可见 normal 层窗口 → AppDelegate.window
/// @return 当前活跃场景的KeyWindow，无可用窗口时返回 nil
FOUNDATION_EXTERN UIWindow * _Nullable JGSKeyWindow(void);

/// 当前窗口所在屏幕的scale
/// iOS 26 起 UIScreen.mainScreen 已废弃，折叠设备存在内外屏，统一通过当前窗口获取
FOUNDATION_EXTERN CGFloat JGSDisplayScale(void);

/// 当前窗口尺寸（折叠设备折叠/展开、分屏时均为当前实际可用尺寸）
FOUNDATION_EXTERN CGSize JGSWindowSize(void);

/// 当前界面方向
/// iOS 13 之后 [UIApplication sharedApplication].statusBarOrientation 已废弃，且折叠设备支持任意窗口尺寸，
/// 统一通过当前KeyWindow所在场景的 effectiveGeometry 获取界面方向（iOS 16+，低版本回退 windowScene.interfaceOrientation）
FOUNDATION_EXTERN UIInterfaceOrientation JGSInterfaceOrientation(void);
FOUNDATION_EXTERN BOOL JGSInterfaceOrientationIsPortrait(void);
FOUNDATION_EXTERN BOOL JGSInterfaceOrientationIsLandscape(void);

// 常用警告消除宏定义
#pragma mark - 常用警告消除宏定义
// 消除performSelector的警告
#define JGSSuppressWarning_PerformSelector(PerformCoding) \
{ \
_Pragma("clang diagnostic push") \
_Pragma("clang diagnostic ignored \"-Warc-performSelector-leaks\"") \
PerformCoding \
_Pragma("clang diagnostic pop") \
}

// 消除方法弃用(过时)的警告
#define JGSSuppressWarning_DeprecatedDeclarations(PerformCoding) \
{ \
_Pragma("clang diagnostic push") \
_Pragma("clang diagnostic ignored \"-Wdeprecated-declarations\"") \
PerformCoding \
_Pragma("clang diagnostic pop") \
}

// 消除未声明的选择器的警告
#define JGSSuppressWarning_UndeclaredSelector(PerformCoding) \
{ \
_Pragma("clang diagnostic push") \
_Pragma("clang diagnostic ignored \"-Wundeclared-selector\"") \
PerformCoding \
_Pragma("clang diagnostic pop") \
}

// 运行时方法交换
#pragma mark - 运行时方法交换
/// 更换方法实现，严谨逻辑实现（实例方法）
/// @param cls 类
/// @param originSelector 原始方法
/// @param swizzledSelector 替换后方法
FOUNDATION_EXTERN void JGSRuntimeSwizzledMethod(Class cls, SEL originSelector, SEL swizzledSelector);

/// 更换方法实现，严谨逻辑实现（类方法）
/// @param cls 类
/// @param originSelector 原始方法
/// @param swizzledSelector 替换后方法
FOUNDATION_EXTERN void JGSRuntimeSwizzledClassMethod(Class cls, SEL originSelector, SEL swizzledSelector);

/// 字符串大小写风格枚举
typedef NS_ENUM(NSInteger, JGSStringCaseStyle) {
    JGSStringLowercase = 0, // 字母小写
    JGSStringUppercase, // 字母大写风格
    JGSStringRandomCase, // 随机，字符串中随机存在大小写
    JGSStringCaseDefault = JGSStringLowercase, // 默认风格
};

typedef JGSStringCaseStyle JGSStringUpperLowerStyle DEPRECATED_MSG_ATTRIBUTE("Use JGSStringCaseStyle derecated");

/// HASH散列算法类型
typedef NS_ENUM(NSInteger, JGSHASHStringType) {
    JGSHASHStringMd5 DEPRECATED_MSG_ATTRIBUTE("Weak hashing algorithm, it is recommended to use CC_SHA256 algorithm for data hashing operation") = 0, // md5
    JGSHASHStringSHA128 DEPRECATED_MSG_ATTRIBUTE("Weak hashing algorithm, it is recommended to use CC_SHA256 algorithm for data hashing operation"), // SHA128
    JGSHASHStringSHA256, // SHA256
    JGSHASHStringSHA384, // SHA384
    JGSHASHStringSHA512, // SHA512
};

/// JGSourceBase框架的bundle名称
#define JGSourceBaseFrameworkBundleName  @"JGSourceBase.framework"

/// JGSourceBase资源bundle名称
/// TODO: ⚠️ 注意与 podspec 文件中 resource_bundles 名称保持一致
#define JGSourceBaseResourceBundleName  @"JGSourceBase.bundle"

@interface JGSBaseUtils : NSObject

/// 获取类所在的bundle
/// 1、源文件引用以及 .a 包 (Pod) 引用：主 Target 的 mainBundle
/// 2、framework（成品包、Pod） 引用：framework
+ (NSBundle *)classBundle;

/// 获取资源bundle
/// 依次在主工程、当前类所在 bundle（Framework 内嵌 bundle / SPM 资源包）中查找 JGSourceBase.bundle
+ (nullable NSBundle *)resourceBundle;

/// 获取资源文件的完整路径
/// 优先从资源 bundle 中查找，兼容 Framework（bundle 内嵌于 framework）、SPM 资源包与 Pod（bundle 拷贝至主工程）三种方式
/// @param resourceFile 资源文件名
+ (nullable NSString *)pathInResourceBundle:(NSString *)resourceFile;

/// 获取资源文件在资源bundle中的路径
/// 一、源文件使用，bundle 为 nil
/// 二、使用 famework + bundle，存在资源 bundle
/// 三、Pod 方式使用，根据 podspec 定义的资源文件使用方式存在差异
/// 1、使用 resource_bundles 方式则存在资源 bundle；
/// 2、使用 resources 则不存在 bundle
/// 3、此处 podspec 使用的 resource_bundles 方式，存在bundle
+ (NSString *)fileInResourceBundle:(NSString *)resourceFile;

/// 从资源bundle中获取图片
/// @param name 图片名称
+ (nullable UIImage *)imageInResourceBundle:(NSString *)name;

/// 获取组件版本
+ (NSString *)version;

@end

NS_ASSUME_NONNULL_END
