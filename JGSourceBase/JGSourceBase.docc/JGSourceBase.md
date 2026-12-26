# ``JGSourceBase``

`JGSourceCode` 通用功能模块：`iOS` 项目常用功能，以及自定义安全键盘。

## Overview

`JGSourceBase` 将 `iOS` 开发中反复出现的通用能力收敛为一套模块，以预编译 `XCFramework` 形态分发（`CocoaPods` `vendored_frameworks` / `Swift Package Manager` `binaryTarget` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，不提供 `subspec`）：

- 基础能力：宏定义、日志、文件工具、窗口与屏幕安全取值
- 系统类分类：`NSString`、`NSDictionary`、`NSData`、`UIColor`、`UIImage`、`UIImageView`（`Data` / `URL` 图片加载，`GIF` 自动播放动画）、`UIApplication` 等
- 数据存储：`Keychain`、`UserDefaults`
- 设备信息：型号映射、安全区、越狱检测、折叠设备（`iPhone Duo`）姿态与铰链
- 加解密：`AES`、`RSA`、`SHA256`、`Base64`
- 组件：`Loading HUD`、`Toast HUD`、`UIAlertController` 便捷封装、网络状态监听、自定义安全键盘
- 安全：应用资源完整性校验（构建期记录 + 运行期比对）
- 互转：`JSON` 与模型转换

最低支持 `iOS 15.0`，需 `Xcode 26.0+`（`iOS 26 SDK` 起）。`Xcode 27` / `iOS 27` / 折叠设备（`iPhone Duo`）适配通过 SDK 版本、`__has_include` 条件编译与运行时 `@available` 隔离，`Xcode 26` 下自动降级编译。`Objective-C` 与 `Swift` 混编，纯 `OC` 工程需配置 `Bridging-Header`。

```objc
#import <JGSourceBase/JGSourceBase.h>

// 折叠设备姿态监听
[JGSDevice startObservingPostureChanges];
JGSDevicePosture posture = [JGSDevice currentPosture];

// 多场景下更可靠的窗口 / 屏幕信息
UIWindow *window = JGSKeyWindow();
CGSize size = JGSWindowSize();
```

## 版本与变更

版本更新记录见 <doc:CHANGELOG>，使用许可见 <doc:LICENSE>。安装方式、折叠设备适配与示例工程说明见仓库根目录 `README`。

## Topics

### 基础与工具

- ``JGSLogger``
- ``JGSFileUtils``

### 设备

- ``JGSDevice``
- ``JGSDevicePosture``
- ``JGSDeviceHingeStatus``

### 加解密

- ``JGSEncryption``
- ``JGSAESEncryption``
- ``JGSRSAEncryption``

### 组件

- ``JGSReachability``
- ``JGSSecurityKeyboard``
- ``JGSLoadingHUD``
- ``JGSToast``

### 安全

- ``JGSIntegrityCheckResourcesHash``
