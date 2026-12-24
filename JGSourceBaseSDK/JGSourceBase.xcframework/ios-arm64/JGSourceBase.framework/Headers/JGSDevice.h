//
//  JGSDevice.h
//  JGSourceBase
//
//  Created by 梅继高 on 2022/2/10.
//  Copyright © 2022 MeiJiGao. All rights reserved.
//

#ifndef JGSDevice_h
#define JGSDevice_h

#import <UIKit/UIKit.h>
#if __has_include(<JGSourceBase/JGSReachability.h>)
#import <JGSourceBase/JGSReachability.h>
#else
#import "JGSReachability.h"
#endif

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(uint, JGSDeviceJailbroken) {
    JGSDeviceJailbrokenNone = 'None',
    JGSDeviceJailbrokenIsBroken = 'Brok',
};

/// 设备姿态（折叠设备 iPhone Duo）
/// 说明：非折叠设备（含直板机、iPad）统一返回 JGSDevicePostureUnknown，
/// 业务侧无需判断设备类型，直接按非 Unknown 处理折叠/展开逻辑即可
typedef NS_ENUM(NSInteger, JGSDevicePosture) {
    JGSDevicePostureUnknown = 0,        // 未知（非折叠设备、或尚无法获取铰链状态）
    JGSDevicePostureFolded,             // 折叠态（外屏、铰链闭合）
    JGSDevicePostureExpandedPortrait,   // 展开态竖屏（内屏、竖屏）
    JGSDevicePostureExpandedLandscape,  // 展开态横屏（内屏、横屏）
};

/// 铰链状态，取值与系统 UIHingeStatus 一致
typedef NS_ENUM(NSInteger, JGSDeviceHingeStatus) {
    JGSDeviceHingeStatusUnknown = -1,       // 未知（非折叠设备、未监听或系统版本过低）
    JGSDeviceHingeStatusClosed = 1,         // 折叠
    JGSDeviceHingeStatusPartiallyOpen = 2,  // 半展开（悬停）
    JGSDeviceHingeStatusFullyOpen = 3,      // 完全展开
};

/// 设备姿态变化通知
/// 折叠设备折叠/展开、旋转屏幕、窗口尺寸变化时发送；object 为 nil，userInfo 携带最新姿态信息
/// userInfo[@"posture"] -> NSNumber(JGSDevicePosture)
/// userInfo[@"hingeStatus"] -> NSNumber(铰链状态，未知时为 -1)
/// userInfo[@"hingeAngle"] -> NSNumber(铰链角度，弧度)
FOUNDATION_EXTERN NSNotificationName const JGSDevicePostureDidChangeNotification;

@interface JGSDevice : NSObject

#pragma mark - APP
/** 获取APP信息， 示例：
 {
     "bundleId": com.xxxx.xxxx,
     "appVersion": 1.0.0,
     "buildNumber": 20210813
 }
 */
+ (NSDictionary *)appInfo;
/// 应用Bundle ID
+ (NSString *)bundleId;
/// 应用version版本号，对应Android VersionName
+ (NSString *)appVersion;
/// 应用build构建号，对应Android VersionCode
+ (NSString *)buildNumber;

/// 系统默认的UserAgent，请勿在应用启动直接调用，启动时调用请注意增加适当延时，约大于0.2秒
+ (NSString *)sysUserAgent;
/// 包含APP版本信息的自定义UserAgent内容，不包含系统UserAgent
+ (NSString *)appUserAgent;

#pragma mark - Device
/**
 * 应用设备相关信息，示例
 {
     "device":  {
             "id": xxxxxxxxxxxxxx,
     },
     "edgeInsets": {
             "top": 20,
             "left": 0,
             "bottom": 34,
             "right": 0,
     },
     "constant": @{
             "navigationBarHeight": 44,
             "tabBarHeight": 49,
     },
 }
 */
+ (NSDictionary<NSString *, id> *)deviceInfo;

/// 获取IDFA广告标示
/// iOS 15前系统：
/// 如在Info中设置了 NSUserTrackingUsageDescription 字段，请不要在应用启动 application:didFinishLaunchingWithOptions 方法中直接调用，以免跟踪弹窗无法弹出导致卡死
/// 如必须在应用启动 application:didFinishLaunchingWithOptions 方法中直接调用，请使用异步/或延时处理（延时可为0）
/// iOS 15及之后系统：
/// 必须在应用启动后 applicationDidBecomeActive: 方法中或方法执行之后调用，否则权限弹窗不展示
+ (nullable NSString *)idfa;
/// 获取iphone手机的设备编号，idfa > idfv > 应用启动后随机生成
+ (NSString *)deviceId;
/// 获取iphone手机的操作系统名称
+ (NSString *)systemName;
/// 获取iphone手机的系统版本号
+ (NSString *)systemVersion;
/// 获取iphone手机的localizedModel
+ (NSString *)localizedModel;
/// 获取iphone手机的自定义名称
+ (NSString *)deviceName;
/// 获取设备信息（设备类型及版本号）
/// 模拟器下返回形如 "iPhone Simulator (arm64)" 的描述信息
+ (NSString *)deviceMachine;
/// 获取设备的真实机型标识（如 "iPhone19,4"、"iPad13,1"）
/// 真机取自 uname().machine；模拟器取自环境变量 SIMULATOR_MODEL_IDENTIFIER，可准确识别模拟的机型
+ (NSString *)deviceMachineIdentifier;
/// 获取iphone手机的Model
/// 依据机型标识在 JGSiOSDeviceList.json 中查找对应产品名（如 iPhone Duo），未命中时回退 deviceMachine
+ (NSString *)deviceModel;

+ (NSString *)ipAddress:(BOOL)preferIPv4; // 获取设备IP地址
+ (NSString *)macAddress API_DEPRECATED("iOS 7之后禁止获取设备Mac地址，所有设备返回相同值", ios(3.0, 7.0));

+ (UIEdgeInsets)safeAreaInsets; // safeAreaInsets
+ (BOOL)isFullScreen; // 刘海屏（全面屏）判断
+ (BOOL)systemVersionBelow:(NSString *)cmp; // 判断手机系统版本是否低于某个版本

#pragma mark - 折叠设备（iPhone Duo）
/// 是否为折叠设备（iPhone Duo 等带铰链的 iPhone）
/// 依据系统 UIHingeInteraction（iOS 27.1+）与设备类型判断，iPad 多窗口等带铰链设备返回 NO
+ (BOOL)isFoldableDevice;
/// 当前系统是否提供铰链状态接口（iOS 27.1+ 且非 iPad/visionOS）
+ (BOOL)isHingeAvailable;
/// 当前设备姿态，非折叠设备返回 JGSDevicePostureUnknown
+ (JGSDevicePosture)currentPosture;
/// 当前铰链状态
+ (JGSDeviceHingeStatus)currentHingeStatus;
/// 当前铰链角度（弧度），未知或不可用时返回 0
+ (CGFloat)currentHingeAngle;
/// 姿态文案，便于日志与调试展示
+ (NSString *)postureString;

/// 开始监听铰链状态（需在窗口创建之后调用）
/// 监听后折叠/展开、旋转、窗口尺寸变化均会发送 JGSDevicePostureDidChangeNotification
/// 非折叠设备调用无副作用，仅开始监听窗口尺寸变化
+ (void)startObservingPostureChanges;
/// 停止监听
+ (void)stopObservingPostureChanges;

#pragma mark - NetworkStatus
+ (BOOL)networkReachable;
+ (JGSReachabilityStatus)reachabilityStatus;
+ (NSString *)reachabilityStatusString;

#pragma mark - 越狱检测
+ (BOOL)isSimulator;

/// 判断APP是否重签名，可用于企业包检测防止重签名
/// APP Store生产环境必定会重签名，请勿使用
+ (BOOL)isAPPResigned:(NSArray<NSString *> *)teamIDs;

/// 防止方法拦截，与常规越狱方法名区别命名，返回值不使用true/false、YES/NO、0/1
/// 写成Bool 方式去检查 ，容易被攻击者hook
+ (JGSDeviceJailbroken)isDeviceJailbroken;

@end

NS_ASSUME_NONNULL_END

#endif /* JGSDevice_h */
