<!--
 * @Author: 梅继高
 * @Date: 2021-01-12 21:25:08
 * @LastEditTime: 2026-12-13 22:00:00
 * @LastEditors: Dengni8023
 * @Description: README.md（DocC 文档概览，权威说明见仓库根目录 README.md）
 * @FilePath: /JGSourceBase/JGSourceBase/JGSourceBase.docc/README.md
-->
# JGSourceBase

`JGSourceCode` 通用功能模块：`iOS` 项目常用功能（`UIAlertController`、`Reachability`、`Loading-HUD`、`Toast-HUD`、设备信息与折叠适配、钥匙串、加解密、`JSON` 转换、应用完整性校验）；自定义安全键盘。

> 本文档为 `DocC` 概览，安装细节、示例工程说明以仓库根目录 `README.md` 为准。

## 环境要求

| 项目 | 要求 |
| --- | --- |
| `iOS` 最低支持版本 | `iOS 15.0`（`JGSourceBase.h` 编译期校验，不区分 `Xcode` 版本） |
| `Xcode` / SDK | `Xcode 26.0+`（`iOS 26 SDK` 起，编译期校验）；已同时验证 `Xcode 26.1` 与 `Xcode 27.2` |
| 高版本适配 | `Xcode 27` / `iOS 27` / `iPhone Duo` 条件编译隔离（`__IPHONE_OS_VERSION_MAX_ALLOWED` / `__has_include` + `@available`），`Xcode 26` 下自动降级编译 |
| `CocoaPods` | `>= 1.10` |
| 语言 | `Objective-C` / `Swift` 混编，纯 `OC` 工程需配置 `Bridging-Header` |

## 模块概览

| 模块 | 内容 |
| --- | --- |
| `Base` | 宏定义、警告消除、`SwizzledMethod`、日志、字符串/`URL` 工具、文件工具、窗口/屏幕安全取值、库总头文件 |
| `Category` | `NSArray`、`NSData`、`NSDate`、`NSDictionary`、`NSNumber`、`NSSet`、`NSString`、`NSURL`、`UIAlertController`、`UIApplication`、`UIColor`、`UIImage`、`DispatchQueue` 等分类 |
| `DataStorage` | `Keychain` 读写、`UserDefaults` 统一入口 |
| `Device` | 设备型号映射、安全区、全面屏、越狱检测、折叠设备姿态与铰链监听 |
| `Encryption` | `AES`、`RSA`、`SHA256`、`Base64` |
| `HUD` | `Loading HUD`、`Toast HUD` |
| `IntegrityCheck` | 应用资源完整性校验：构建期记录脚本 + 运行期异步比对 |
| `JSON` | `JGSJSON`：`JSON` 与模型互转 |
| `Reachability` | 网络状态获取与多监听者监听 |
| `SecurityKeyboard` | 自定义安全键盘（字母/数字/符号/身份证号键盘、输入内容内存加密） |

## 引入方式

仅提供预编译 `XCFramework` 二进制引入（`Pod` 通过 `vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，`Package.swift` 通过 `binaryTarget` 引用同一产物；不再提供 `subspec`）：

```ruby
pod 'JGSourceBase'
```

```swift
// Package.swift
.package(path: "../JGSourceBase")
```

`XCFramework` 由 `JGSBaseLab/Tools/build_xcframework.sh` 生成，已静态合入 `MBProgressHUD` 并内嵌 `JGSourceBase.bundle`，使用前需与消费工程使用同一 `Xcode` 构建。

## 折叠设备（`iPhone Duo`）适配

`iOS 27.1` 起接入系统铰链能力（`UIHingeInteraction` / `UIHingeStatus`），以 `__has_include` + `@available` 双重保护，低版本系统与非折叠设备自动降级。

```objc
[JGSDevice startObservingPostureChanges];          // 开启姿态监听
JGSDevicePosture posture = [JGSDevice currentPosture];
// JGSDevicePostureUnknown / Folded / ExpandedPortrait / ExpandedLandscape
```

1. 折叠、展开、旋转、窗口尺寸变化时发送 `JGSDevicePostureDidChangeNotification`
2. 安全区、全面屏、键盘尺寸、设备信息不再单例缓存，折叠/展开后实时更新
3. 库内已统一替换 `UIScreen.mainScreen`、`UIApplication.keyWindow`、`statusBarOrientation` 等废弃/多场景下不准确的 `API`
4. 示例工程：折叠态、展开态竖屏与直板机一致使用单栏 UI；展开态横屏使用 `UISplitViewController` 左右分屏，并支持通栏/分列两种导航栏样式

## 相关文档

- 版本更新记录：<doc:CHANGELOG>
- 开源许可：<doc:LICENSE>
- 安全键盘设计说明：仓库 `JGSourceBase/JGSSecurityKeyboard/README.md`
- 应用完整性校验说明：仓库 `JGSourceBase/JGSIntegrityCheck/README.md`

## 仓库开源地址

GitHub: [https://github.com/dengni8023/JGSourceBase](https://github.com/dengni8023/JGSourceBase)
OSChina: [https://gitee.com/dengni8023/JGSourceBase](https://gitee.com/dengni8023/JGSourceBase)
