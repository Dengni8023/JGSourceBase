<!--
 * @Author: 梅继高
 * @Date: 2021-01-12 21:25:08
 * @LastEditTime: 2026-12-26 00:52:53
 * @LastEditors: Dengni8023
 * @Description: README.md
 * @FilePath: /JGSourceBase/README.md
-->
# JGSourceBase

`JGSourceCode` 通用功能模块：`iOS` 项目常用功能（`UIAlertController`、`Reachability`、`Loading-HUD`、`Toast-HUD`、设备信息与折叠适配、钥匙串与`UserDefaults`、加解密、`JSON` 转换、应用完整性校验）；自定义安全键盘。

## 环境要求

| 项目 | 要求 |
| --- | --- |
| `iOS` 最低支持版本 | `iOS 15.0`（`JGSourceBase.h` 中通过 `__ENVIRONMENT_IPHONE_OS_VERSION_MIN_REQUIRED__` 编译期校验，低于该版本直接 `#error`） |
| `Xcode` / SDK | `Xcode 26.0+`（`iOS 26 SDK` 起；`__IPHONE_OS_VERSION_MAX_ALLOWED` 编译期校验，低于该版本直接 `#error`）；已同时验证 `Xcode 26.1` 与 `Xcode 27.2` |
| 高版本适配 | `Xcode 27` / `iOS 27` / 折叠设备（`iPhone Duo`）相关代码全部通过条件编译隔离，`Xcode 26` 下自动降级编译；部署版本不区分 `Xcode` 版本，统一为 `iOS 15.0`（详见 [iOS 27 / iPhone Duo 适配事项](#ios-27--iphone-duo-适配事项)） |
| `CocoaPods` | `>= 1.10` |
| 语言 | `Objective-C` / `Swift` 混编（纯 `OC` 工程需配置 `Bridging-Header`，见下文） |

> `1.4.7` 起最低支持版本保持 `iOS 15.0`，最低支持 `Xcode 26.0+`（`Xcode 27` / `iOS 27` / `iPhone Duo` 适配经条件编译隔离），并按 `iOS 27` SDK 清理了全部已废弃`API`；高版本能力通过 `__IPHONE_OS_VERSION_MAX_ALLOWED`、`__has_include` 编译期条件编译与运行时 `@available` 隔离，`Xcode 26` 下自动降级编译（详见 [CHANGELOG](JGSourceBase/JGSourceBase.docc/CHANGELOG.md)）。

## `iOS 27` / `iPhone Duo` 适配事项

`1.4.7` 起同时支持 `Xcode 26.1`（`iOS 26.1 SDK`）与 `Xcode 27.2`（`iOS 27.2 SDK`）构建运行；`iOS 27` / `iPhone Duo` 新增 `API` 一律通过条件编译 + 运行时 `@available` 双重隔离，`Xcode 26` 下自动降级编译，`iOS 27.2` 特性在低版本系统上自动回退，部署版本统一为 `iOS 15.0`。

### 条件编译策略

| 能力 | 编译期条件 | 运行时保护 | 低版本行为 |
| --- | --- | --- | --- |
| `iOS 27.1` 铰链 API（`UIHinge` / `UIHingeInteraction`） | `#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_1 && __has_include(<UIKit/UIHingeInteraction.h>)` | `if (@available(iOS 27.1, *))` | `Xcode 26.1` 无该头文件，整段不参与编译；低版本系统不创建交互对象，`JGSDevice` 恒返回非折叠状态 |
| `iOS 27.0` 场景方向回调（`supportedInterfaceOrientationsForWindowScene:`） | `#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0` | `API_AVAILABLE(ios(27.0))` | `Xcode 26.1` 不声明该方法，Demo 沿用 `Info.plist` 方向配置 |
| `iOS 26.0` 场景几何回调（`windowScene:didUpdateEffectiveGeometry:`） | `API_AVAILABLE(ios(26.0))` | 系统仅在 `iOS 26+` 调用 | 低版本不走该回调，由 `viewWillTransitionToSize:` 等传统回调刷新布局 |
| `iOS 26.0` 弃用 API（`UIScreen.mainScreen`、`UIWindow.initWithFrame:`、`windowScene.interfaceOrientation`） | `#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0` | 优先走新 API，旧 API 仅在兜底分支使用 | 兜底分支屏蔽弃用告警，保证 `iOS 15-25` 可运行 |
| `iOS 16.0` 场景方向（`effectiveGeometry.interfaceOrientation`） | `#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_16_0` | `if (@available(iOS 16.0, *))` | 低版本降级为 `windowScene.interfaceOrientation` |
| `iOS 17.0` 截屏态（`traitCollection.sceneCaptureState`） | 运行时 `@available(iOS 17.0, *)` | 低版本回退 `UIScreen.mainScreen.isCaptured` | — |

### 适配事项清单

| # | 事项 | 涉及文件 | 适配内容 |
| --- | --- | --- | --- |
| 1 | 最低版本与双 `Xcode` 校验 | `JGSourceBase.h` | 部署版本低于 `iOS 15.0`、SDK 低于 `iOS 26.0`（`Xcode 26.0`）直接 `#error`；`Xcode 26.1`、`Xcode 27.2` 均可通过编译 |
| 2 | 多场景窗口取值 | `JGSBaseUtils.m` | `JGSKeyWindow()` 按「前台 Active/Inactive 场景 KeyWindow → 前台 normal 层窗口 → 全部场景可见窗口 → AppDelegate.window」查找，替代 `UIApplication.keyWindow` |
| 3 | 界面方向取值 | `JGSBaseUtils.m` | `JGSInterfaceOrientation()` 优先 `effectiveGeometry.interfaceOrientation`（`iOS 16+`），旧 `windowScene.interfaceOrientation`（`iOS 26` 起弃用）仅作低版本兜底；无窗口时以竖屏为默认值 |
| 4 | 屏幕缩放与窗口尺寸 | `JGSBaseUtils.m` | `JGSDisplayScale()` / `JGSWindowSize()` 优先取当前窗口及其场景屏幕，无窗口时按已连接场景屏幕回退，`UIScreen.mainScreen` 仅作条件编译最后兜底 |
| 5 | 屏幕捕获态 | `JGSSecurityKeyboard.m` | 安全键盘高亮判断在 `iOS 17+` 使用窗口 `traitCollection.sceneCaptureState`，低版本回退 `UIScreen.mainScreen.isCaptured` |
| 6 | 折叠设备能力 | `JGSDevice.h/.m` | 新增 `JGSDevicePosture` / `JGSDeviceHingeStatus` 与 `isFoldableDevice`、`isHingeAvailable`、`currentPosture`、`currentHingeStatus`、`currentHingeAngle`、`postureString`；`UIHingeInteraction` 挂载到当前 `KeyWindow`，回调实时更新铰链状态与角度 |
| 7 | 姿态变化监听 | `JGSDevice.m` | `startObservingPostureChanges` / `stopObservingPostureChanges` 监听应用激活、设备方向变化及铰链回调，姿态或窗口尺寸变化时发送 `JGSDevicePostureDidChangeNotification`，未变化不重复发送 |
| 8 | 去缓存实时取值 | `JGSDevice.m`、`JGSKeyboardConstants.m` | `safeAreaInsets`、`isFullScreen`、`deviceInfo`、`JGSKeyboardSizeInfo()` 不再单例缓存，折叠/展开、旋转、多窗口切换后实时读取 |
| 9 | 安全键盘尺寸刷新 | `JGSSecurityKeyboard.m` | 键盘高度按 `UIKeyboardWillChangeFrameNotification` 实时计算，`safeAreaInsets` 取当前 `JGSKeyWindow()`，折叠/展开、转屏后跟随更新 |
| 10 | 系统弹窗窗口 | `UIAlertController+JGSBase.m` | 弹窗窗口优先 `initWithWindowScene:` 挂载到当前场景，场景切换或窗口场景不一致时重建；无场景旧工程才走 `initWithFrame:` 兜底 |
| 11 | 设备标识与机型映射 | `JGSDevice.m`、`JGSiOSDeviceList.json` | 新增 `deviceMachineIdentifier`（模拟器取 `SIMULATOR_MODEL_IDENTIFIER`，真机取 `uname().machine`），设备清单补充 `iPhone Duo`（`iPhone19,4`）、`iPhone 18 Pro` 等新机型 |
| 12 | Demo 自适应布局 | `SceneDelegate.m`、`Classes/Split/` | 折叠态/展开态竖屏/直板机使用单栏，展开态横屏使用 `UISplitViewController`；实现 `didUpdateEffectiveGeometry:` 与 `supportedInterfaceOrientationsForWindowScene:`；外屏悬浮状态栏区域用导航栏同色补齐 |

### 构建验证

两种 `Xcode` 分别构建 `JGSourceBase` 与 `JGSourceBaseDemo`（均使用 `workspace`，`Pods` 依赖随工程安装）：

```bash
# Xcode 27.2（iOS 27.2 SDK）
xcodebuild -workspace JGSourceBase.xcworkspace -scheme JGSourceBase \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/jgs-dd-27 ENABLE_USER_SCRIPT_SANDBOXING=NO build

# Xcode 26.1（iOS 26.1 SDK）
DEVELOPER_DIR="/Applications/Xcode 26.1.app/Contents/Developer" \
xcodebuild -workspace JGSourceBase.xcworkspace -scheme JGSourceBase \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/jgs-dd-26 ENABLE_USER_SCRIPT_SANDBOXING=NO build
```

将 `-scheme` 改为 `JGSourceBaseDemo` 可验证示例工程；两个 `Xcode` 下 `framework` 与 `Demo` 源码均为 0 错误、0 新增弃用告警（第三方 `Pods` 自身告警除外）。

> 说明：`ENABLE_USER_SCRIPT_SANDBOXING=NO` 用于规避受限环境下 `CocoaPods` 的 `Check Pods Manifest.lock` 脚本阶段 `sandbox-exec: Operation not permitted` 报错，与 `JGSourceBase.podspec` 中 `user_target_xcconfig` 默认配置一致。

> 签名配置约束：脚本运行与构建验证过程不得修改工程中已手动配置的证书（`CODE_SIGN_IDENTITY`）、开发团队（`DEVELOPMENT_TEAM`）、描述文件（`PROVISIONING_PROFILE_SPECIFIER`）及授权文件（`CODE_SIGN_ENTITLEMENTS`）等签名相关设置，保持手动配置原样；验证构建仅执行普通 `xcodebuild` 构建，不重写签名字段。`JGSBaseLabUse.sh` 通过 XcodeGen 重新生成工程时会以 `Dependencies/*.yml` 为准，执行前需确认脚本配置与当前手动签名配置一致，避免覆盖已手动修改的签名设置。

## 功能模块

### Base - 通用定义、功能模块、`iOS` 项目常用功能

1. 常用宏定义、常用警告消除、`SwizzledMethod` 的严谨实现
2. 通用日志控制功能（`JGSLog`，可配置日志模式、级别、是否使用 `NSLog`、单条长度限制与截断方式）
3. 字符串、`URL` 常用方法
4. `Block` 循环引用常用定义 `weak`、`strong` 快捷处理
5. `NSDictionary` 便捷取指定类型值方法
6. `NSJSONSerialization` 便捷方法封装
7. `UIColor` 便捷方法封装
8. 窗口、屏幕相关安全取值接口（`JGSKeyWindow()`、`JGSDisplayScale()`、`JGSWindowSize()`、`JGSInterfaceOrientation()`），替代 `UIScreen.mainScreen`、`keyWindow`、`statusBarOrientation` 等在多场景（分屏、折叠、多窗口）下不准确的`API`
9. 文件工具（`JGSFileUtils`）

### Category - 系统类便捷分类

`NSArray`、`NSData`、`NSDate`、`NSDictionary`、`NSNumber`、`NSObject`、`NSSet`、`NSString`、`NSURL`、`UIAlertController`、`UIApplication`、`UIColor`、`UIImage`、`UIImageView`、`DispatchQueue` 等常用扩展。

`UIImageView` 新增 `jg_setImageWithData:` / `jg_setImageWithURL:` 加载未知格式图片：`GIF` 自动逐帧播放动画，普通图片按静态图展示；支持占位图与完成回调，基于系统 `ImageIO` 与 `CADisplayLink` 实现，不依赖第三方库（详见 `UIImageView+JGSBase.h`）。

### DataStorage - 本地数据存储

1. `Keychain` 便捷读写封装：保存、读取、删除（`JGSKeychainUtils`）
2. `UserDefaults` 统一入口（`JGSUserDefaults`，`NSUserDefaults` 子类，便于业务统一标识与按需扩展）

### Device - 设备信息与折叠设备适配

1. 设备型号、系统版本、屏幕尺寸、安全区、是否全面屏、越狱检测等基础信息
2. 设备型号映射基于本地资源文件（`JGSiOSDeviceList.json` 及其加密产物 `JGSiOSDeviceList.json.sec`），支持在线更新
3. 设备标识：`deviceMachine`（`iPhone19,4` 形式）、`deviceMachineIdentifier`（模拟器取 `SIMULATOR_MODEL_IDENTIFIER`，真机取 `uname().machine`）
4. **折叠设备（`iPhone Duo`）能力**：`isFoldableDevice`、`isHingeAvailable`、`currentPosture`、`currentHingeStatus`、`currentHingeAngle`、`postureString`
5. 折叠/展开/旋转/窗口尺寸变化监听：`startObservingPostureChanges`、`stopObservingPostureChanges`，变化时发送 `JGSDevicePostureDidChangeNotification`
6. 设备信息、安全区、全面屏、键盘尺寸等不再单例缓存，折叠/展开后实时更新

### Encryption - 加解密

1. `AES` 加解密（`JGSAESEncryption`）：`Data`、`String`、文件，支持 `AES-128` / `AES-256`
2. `RSA` 加解密（`JGSRSAEncryption`）
3. 文件 `Hash`（`SHA256`，`MD5` / `SHA128` 已标记废弃）与 `Base64` 编解码（`JGSEncryption`）

### HUD - `Loading-HUD`、`Toast-HUD` 显示

1. 显示 `Loading HUD` 方法封装
2. 显示 `Toast HUD` 方法封装

### IntegrityCheck - 应用完整性校验（资源文件校验）

1. 打包阶段脚本自动记录 `.app` 包内资源文件 `SHA256` 与 `Info.plist` 内容
2. 运行阶段异步比对，识别资源替换、配置篡改、重打包
3. 支持五类黑白名单配置，适配应用商店重签名场景

详见 [使用手册](JGSourceBase/JGSIntegrityCheck/README.md)。

### JSON - `JSON` 与模型互转（`Swift`）

`JGSJSON` 提供轻量 `JSON` 解析与模型互转：内置基础类型（数值、`Bool`、`String`、`URL`、集合、可选值）、`NS` 桥接类型（`NSString`、`NSNumber`、`NSArray`、`NSDictionary` 等）转换，并支持 `RawRepresentable`、`Comparable`、`Measurable`、`JGSTransformable` 等自定义类型按需接入。

### Reachability - 网络状态监听

1. 网络状态获取、监听，支持多监听者

### SecurityKeyboard - 自定义安全键盘

1. 字母键盘支持单字母大小写切换、选中大写
2. 符号键盘支持与数字混合展示，支持全角、半角字符
3. 数字键盘支持随机/非随机
4. 输入内容内存加密存储（整体 `AES` 加密或逐字符加密），禁止复制、粘贴
5. 按设备形态与横竖屏推荐键盘高度并自适应按键尺寸；转屏、折叠/展开自动刷新；工具条高度固定 `44pt`，`iOS 26` 起隐藏系统按钮气泡效果

详见 [设计说明](JGSourceBase/JGSSecurityKeyboard/README.md)。

## 目录结构

```
JGSourceBase
├── JGSourceBase              # 库源码
│   ├── JGSBase               # 基础定义、日志、文件、窗口工具
│   ├── JGSCategory           # 系统类分类
│   ├── JGSDataStorage        # UserDefaults / Keychain
│   ├── JGSDevice             # 设备信息、折叠设备适配（含设备清单资源）
│   ├── JGSEncryption         # AES / RSA / Hash
│   ├── JGSHUD                # Loading / Toast
│   ├── JGSIntegrityCheck     # 应用完整性校验（含打包脚本、文档）
│   ├── JGSJSON               # JSON 转换
│   ├── JGSReachability       # 网络状态
│   ├── JGSSecurityKeyboard   # 自定义安全键盘（含设计文档）
│   ├── JGSourceBase.docc     # DocC 文档（README、CHANGELOG、LICENSE）
│   └── JGSourceBase.h        # 库总头文件
├── JGSourceBaseDemo          # 示例工程（根工程 JGSourceBaseDemo Target 的源码与资源）
├── JGSBaseLab                # 多功能验证工程（四种引入方式可切换，详见下文）
│   ├── Dependencies          # XcodeGen 依赖片段（base / framework / pod / spm / source）
│   └── Tools                 # generate_assets.py 等资源生成脚本
├── JGCommandLine             # 设备清单维护等命令行工具
├── JGSScripts                # 构建脚本（XCFramework 构建、版本同步、完整性校验、依赖模式切换、隐私 API 扫描等）
├── JGSourceBase.bundle       # 资源 Bundle
├── JGSourceBaseSDK           # 预编译产物（XCFramework + buildinfo，纳入版本管理）
├── Package.swift             # Swift Package（binaryTarget -> JGSourceBaseSDK/JGSourceBase.xcframework）
└── JGSourceBase.podspec      # Pod 配置
```

## 使用方法

### `Podfile` 引入

`JGSourceBase.podspec` 仅提供预编译 `JGSourceBaseSDK/JGSourceBase.xcframework`（`vendored_frameworks`，与 `Package.swift` 的 `binaryTarget` 指向同一产物）：

```ruby
# 本地路径引入（推荐；产物位于 JGSourceBaseSDK/，可执行 JGSBuildXCFramework.sh 重建）
pod 'JGSourceBase', :path => '../JGSourceBase'

# 远程引入（对应 tag 源码已包含 JGSourceBaseSDK/JGSourceBase.xcframework）
pod 'JGSourceBase'
```

要点：

1. **不再支持 `subspec`**：`Base`、`Category`、`DataStorage`、`Device`、`Encryption`、`HUD`、`IntegrityCheck`、`JSON`、`Reachability`、`SecurityKeyboard` 全部随 `JGSourceBase.xcframework` 一次引入，`pod 'JGSourceBase/xxx'` / `:subspecs => [...]` 写法已失效
2. XCFramework 已静态合入 `MBProgressHUD`、内嵌 `JGSourceBase.bundle`（`JGSiOSDeviceList.json.sec`、`JGSIntegrityCheckRecordResourcesHash.sh`、`PrivacyInfo.xcprivacy`、图片资源），使用方无需再声明 `MBProgressHUD` 依赖或额外拷贝资源
3. `JGSourceBaseSDK/JGSourceBase.xcframework` 已纳入版本管理；如使用与已有产物不同的 `Xcode`（`Swift` 接口文件与编译器版本需匹配）或源码有变更，执行 `./JGSScripts/JGSBuildXCFramework.sh` 重新生成，`JGSBaseLabUse.sh` 会自动检测并按需重建
4. `JGSourceBase.xcframework` 为动态 `Framework`，`pod` 会将其嵌入到 `YourApp.app/Frameworks/`，`JGSourceBase.bundle` 位于 framework 内部；`JGSBaseUtils` 的 `resourceBundle` / `pathInResourceBundle:` 已兼容该路径
5. `JGSourceBase.podspec` 的 `spec.version` 优先取 `git describe --abbrev=0 --tags`，获取 Tag 失败时回退读取 `JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig` 的 `MARKETING_VERSION`

### 源码 / `Framework` 引入

将 `JGSourceBase` 目录整体拖入工程，或自行打包 `Framework`，同时需保证 `JGSourceBase.bundle` 资源随包发布（设备型号映射、完整性校验脚本等资源位于该 `Bundle` 内）。

### `XCFramework` 构建（`Pod` / `Swift Package Manager` 共用）

`Pod` 与 `Swift Package Manager` 均引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，由根工程 `BuildFramework` Target（Aggregate，Scheme `BuildFramework`）或脚本 `JGSScripts/JGSBuildXCFramework.sh` 生成：

```bash
# 方式一：Xcode 选择 JGSourceBase.xcodeproj 的 BuildFramework Scheme 构建，或命令行执行
xcodebuild -project JGSourceBase.xcodeproj -scheme BuildFramework build

# 方式二：直接执行脚本生成 XCFramework（device arm64 + simulator arm64/x86_64）
./JGSScripts/JGSBuildXCFramework.sh

# 指定 Xcode 构建（跨 Xcode 使用时按消费者所用 Xcode 重新生成）
DEVELOPER_DIR="/Applications/Xcode 26.1.app/Contents/Developer" \
  ./JGSScripts/JGSBuildXCFramework.sh
```

要点：

1. 产物 `JGSourceBaseSDK/JGSourceBase.xcframework` 含 `ios-arm64` 与 `ios-arm64_x86_64-simulator` 两个切片，开启 `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`（含 `.swiftinterface`）
2. `MBProgressHUD` 由 `JGSourceBase.xcodeproj` 通过 `Swift Package Manager` 引入（`https://github.com/jdg/MBProgressHUD.git`，`Package.resolved` 锁定 `1.4.0`）并静态链接合入，使用方无需再额外链接；`JGSBaseLab` 的 `source` 模式随 `JGSourceBase` Target 复用该依赖
3. `JGSourceBase.bundle` 内嵌于 `JGSourceBase.framework` 内（`Pod` / `Framework` / `SPM` 产物结构一致），`JGSBaseUtils` 的 `resourceBundle` / `pathInResourceBundle:` 已兼容「Framework 内嵌 bundle」「主工程资源 bundle」「源码直接引入」等资源查找路径
4. `Swift` 接口文件随构建所用 `Xcode` 的 `Swift` 编译器版本生成，低版本 `Xcode` 无法消费高版本 `Xcode` 生成的接口文件；请始终使用使用方工程所在 `Xcode` 构建 `XCFramework`（`JGSBaseLabUse.sh` 已自动处理）
5. `JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo` 记录 `XCODE`、`SDK` 与 `SOURCE_HASH`（`JGSourceBase` 目录全部文件的 `SHA-256`，按路径排序、忽略 `.DS_Store`）；`JGSBaseLabUse.sh` 在 `Xcode` 版本或源码 Hash 变化时自动重建，单独查看 Hash 可执行 `JGSBuildXCFramework.sh --source-hash`

### `Swift Package Manager` 引入

仓库根目录提供 `Package.swift`，以 `binaryTarget` 方式提供预编译的 `JGSourceBaseSDK/JGSourceBase.xcframework`：

```swift
// Package.swift（消费者工程）
dependencies: [
    .package(path: "../JGSourceBase"),
]
```

> 说明：`JGSourceBase` 为 `Objective-C` + `Swift` 混编，`SwiftPM` 单 `target` 不支持混编源码，因此 `Package.swift` 使用 `binaryTarget(path: "JGSourceBaseSDK/JGSourceBase.xcframework")`；`JGSourceBaseSDK/` 已纳入版本管理，切换 `Xcode` 或 `JGSourceBase` 源码变更后，`JGSScripts/JGSBaseLabUse.sh` 会根据 `JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo` 中记录的 `XCODE` / `SOURCE_HASH` 自动检测并重建。

## 折叠设备（`iPhone Duo`）适配

`iOS 27.1` 起系统提供铰链能力（`UIHingeInteraction` / `UIHingeStatus`），库内以 `__has_include(<UIKit/UIHingeInteraction.h>)` + `@available` 双重保护接入，低版本系统、非折叠设备上自动降级，业务侧无需判断设备类型。

```objc
#import <JGSourceBase/JGSourceBase.h>

// 1. 启动时开启姿态监听
[JGSDevice startObservingPostureChanges];

// 2. 监听姿态变化
[[NSNotificationCenter defaultCenter] addObserver:self
                                         selector:@selector(devicePostureDidChange:)
                                             name:JGSDevicePostureDidChangeNotification
                                           object:nil];

// 3. 按姿态调整 UI
- (void)devicePostureDidChange:(NSNotification *)notification {
    // 非折叠设备（直板机、iPad）恒为 JGSDevicePostureUnknown
    switch ([JGSDevice currentPosture]) {
        case JGSDevicePostureFolded:            // 折叠态（外屏）
        case JGSDevicePostureExpandedPortrait:  // 展开态竖屏（内屏）
            break; // 沿用单栏（直板机）UI
        case JGSDevicePostureExpandedLandscape: // 展开态横屏（内屏）
            break; // 使用 UISplitViewController 左右分屏
        case JGSDevicePostureUnknown:
        default:
            break;
    }
}
```

要点：

1. `JGSDevice.currentPosture` 综合铰链状态与窗口宽高判定，`JGSDevice.currentHingeStatus` / `currentHingeAngle` 可获取原始铰链数据（角度为弧度）
2. 折叠、展开、旋转、窗口尺寸变化均会触发通知；姿态未变化时不会重复发送
3. 展开态横屏下 `safeAreaInsets.top` 为 `0`、状态栏以 `overlay` 形式浮于右上角，无法通过安全区避让，自定义顶部栏需自行预留状态栏高度（`JGSWindowSize()` 与 `JGSDevice.safeAreaInsets` 实时取值）
4. 多场景（`UIScene`）下窗口、屏幕、方向信息以 `JGSKeyWindow()` / `JGSWindowSize()` / `JGSInterfaceOrientation()` 为准，勿直接使用 `UIScreen.mainScreen`、`UIApplication.keyWindow`、`statusBarOrientation`

### Demo 分屏布局与导航栏样式

`JGSourceBaseDemo` 演示了完整的自适应方案（`Classes/Split/`）：

| 设备形态 | 布局 | 导航栏 |
| --- | --- | --- |
| 折叠态（外屏） | 单栏（普通直板机 UI） | 顶部单条导航栏，与直板机一致从屏幕顶端开始 |
| 展开态竖屏 | 单栏（普通直板机 UI） | 顶部单条导航栏 |
| 展开态横屏 | `UISplitViewController` 双列，左列功能列表 + 右列详情 | 通栏 / 左右分列（可切换） |
| 普通直板机 | 单栏（普通直板机 UI） | 顶部单条导航栏 |

分屏导航栏支持两种样式，通过 `JGSDemoAdaptiveRootViewController.usesUnifiedNavigationBar` 切换（`NSUserDefaults` 持久化，键 `JGSDemoUnifiedSplitNavigationBar`），Demo 首页「分屏布局 - 导航栏样式」入口可实时切换：

- `YES`（默认）：顶部一条横跨左右两列的通栏导航栏，两列自身导航栏隐藏，样式与直板机一致
- `NO`：左右两列分别展示各自导航控制器的导航栏

> 通栏导航实现要点：`splitViewController.view` 保持全屏（不可整体下移，否则破坏两列安全区计算），通过 `additionalSafeAreaInsets.top = 导航栏总高度` 让子控制器内容避让，并将通栏导航栏 `bringSubviewToFront`。
>
> 分屏右列控制器按全宽绘制、由 `safeAreaInsets.left` 裁切显示，其内容必须相对 `view.safeAreaLayoutGuide` 布局，否则会被左列遮挡。

折叠设备外屏（折叠态）的状态栏为**悬浮样式**：`safeAreaInsets.top` 为 `0`、状态栏浮于右上角，`UINavigationBar` 的背景不会延伸到屏幕顶端，顶部会露出一条与导航栏不同色的空隙。Demo 以「导航栏顶部与 `safeAreaInsets.top` 的差值」判断是否存在该空隙，并用导航栏同色背景补齐，因此外屏与普通直板机一样表现为导航栏贴顶；直板机上二者差值为 `0`，不会重复绘制。

普通直板机（非折叠设备）可通过启动参数 `-JGSForceSplitLayout YES` 强制进入分屏布局，便于在模拟器中调试。

## 示例工程

`JGSourceBaseDemo` 覆盖全部子模块的调用示例，统一由根工程 `JGSourceBase.xcodeproj` 的 `JGSourceBaseDemo` Target 提供（不再单独维护 `.xcodeproj` / `.xcworkspace`），源码与资源位于 `JGSourceBaseDemo/`，可直接通过根 Workspace 运行：

```bash
pod install        # 或执行 JGSScripts/JGSPodInstall.sh，安装根 Pods（含 JGSourceBaseDemo 依赖）
open JGSourceBase.xcworkspace
# 选择 JGSourceBaseDemo scheme 运行
```

折叠设备调试：`Xcode` 中选择 `iPhone Duo` 模拟器（`iPhone19,4`），通过设备菜单旋转/折叠外屏观察布局切换。

## `JGSBaseLab` 多引入方式验证工程

`JGSBaseLab` 用于验证 `JGSourceBase` 的四种引入方式，业务代码统一 `import JGSourceBase`。`JGSBaseLab.xcodeproj` 已添加到根 `JGSourceBase.xcworkspace` 统一管理（与 `JGSourceBase.xcodeproj`、根 `Pods.xcodeproj` 共用同一 Workspace），模式切换由脚本完成。默认模式为 `source`（源码实时编译，便于实时调试 `JGSourceBase` 源码修改）：

| 模式 | 引入方式 | 工程入口 | 依赖产物 / 目录 | Bundle ID |
| --- | --- | --- | --- | --- |
| `framework` | 直接嵌入 `JGSourceBaseSDK/JGSourceBase.xcframework` | 根 `JGSourceBase.xcworkspace`（scheme `JGSBaseLab`） | `JGSourceBaseSDK/JGSourceBase.xcframework`（自动构建） | `com.meijigao.JGSourceBaseLab-Framework` |
| `pod` | `CocoaPods` 本地 Pod（`:path` 指向仓库根目录，podspec `vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，不支持 `subspec`） | 根 `JGSourceBase.xcworkspace`（脚本在根 `Podfile` 追加 `JGSBaseLab` target 并执行 `pod install`） | 根 `Podfile` → `JGSourceBaseSDK/JGSourceBase.xcframework` | `com.meijigao.JGSourceBaseLab-Pod` |
| `spm` | 本地 `Swift Package`（`binaryTarget`） | 根 `JGSourceBase.xcworkspace`（scheme `JGSBaseLab`） | `Package.swift` → `JGSourceBaseSDK/JGSourceBase.xcframework`（自动构建） | `com.meijigao.JGSourceBaseLab-SPM` |
| `source` | Link Binary 链接根 Workspace 下 `JGSourceBase` Target 的构建产物 `JGSourceBase.framework`（源码实时编译，改源码后重新运行即生效） | 根 `JGSourceBase.xcworkspace`（scheme `JGSBaseLab`） | Workspace 下 `JGSourceBase` / `JGSourceBase.bundle` 构建产物（`MBProgressHUD` 经 SPM 随 `JGSourceBase` Target 静态链接） | `com.meijigao.JGSourceBaseLab-Source` |

```bash
# 切换引入方式（生成 project.yml / 重新生成工程 / 准备依赖）
./JGSScripts/JGSBaseLabUse.sh            # 不传参数默认 source
./JGSScripts/JGSBaseLabUse.sh source     # 显式指定 source（源码实时编译，默认）
./JGSScripts/JGSBaseLabUse.sh framework
./JGSScripts/JGSBaseLabUse.sh pod
./JGSScripts/JGSBaseLabUse.sh spm

# 按脚本输出的命令经根 Workspace 构建；各模式使用独立 DerivedData 目录
xcodebuild -workspace JGSourceBase.xcworkspace -scheme JGSBaseLab \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' \
  -derivedDataPath JGSBaseLab/.build/source/DerivedData build
```

工程组织要点：

1. 依赖片段拆分：`Dependencies/base.yml` 为公共工程配置，`framework.yml` / `pod.yml` / `spm.yml` / `source.yml` 仅声明各自依赖，`project.yml` 由 `JGSBaseLabUse.sh` 生成 `include` 内容；仓库内当前提交的工程为默认的 `source` 模式
2. 统一 Workspace 与模式隔离：`JGSBaseLab/JGSBaseLab.xcodeproj` 始终包含在根 `JGSourceBase.xcworkspace` 中统一管理；各模式仅隔离 `DerivedData`（`JGSBaseLab/.build/<mode>/DerivedData`）。`pod` 模式由 `JGSBaseLabUse.sh` 在根 `Podfile` 追加 `JGSBaseLab` target 并执行 `pod install`，切换其它模式时自动移除并清理；非 `pod` 模式修改 `project.yml` / 工程文件即可，不影响 Demo 依赖
3. 模式标识：`JGS_DEPENDENCY_MODE` 构建设置写入 `Info.plist` 的 `JGS_DependencyMode`，用于 `Bundle ID` 后缀及关于页（V05）「引入方式」只读展示
4. 资源查找：`framework` / `pod` / `spm` 模式下 `JGSourceBase.bundle` 随 `JGSourceBase.framework` 嵌入 `.app/Frameworks/`（`pod` 模式通过 `vendored_frameworks` 引入同一 `XCFramework`，不再把 bundle 拷贝到 `.app/` 根目录）；`source` 模式复用 Workspace 下 `JGSourceBase.bundle` 构建产物，拷贝至 `.app/JGSourceBase.bundle`；库内 `JGSBaseUtils.resourceBundle` / `pathInResourceBundle:` 均自动定位
5. `JGSourceBaseSDK/JGSourceBase.xcframework` 由 `JGSScripts/JGSBuildXCFramework.sh` 生成并纳入版本管理（仅 `.build/` 等构建产物忽略），`JGSBaseLabUse.sh` 的 `framework` / `pod` / `spm` 模式开始前均会比对 `JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo` 中记录的 `Xcode` 版本与 `SOURCE_HASH`（`JGSourceBase` 目录文件 Hash），缺失或任一不一致时自动重建
6. 源码实时调试（`source` 模式，默认）：不使用子工程（`projectReferences`）引入，`Dependencies/source.yml` 在 Link Binary With Libraries 中添加根 Workspace 下 `JGSourceBase` Target 的构建产物引用（`JGSourceBase.framework`，`sourceTree = BUILT_PRODUCTS_DIR`，由 `JGSBaseLabUse.sh` 生成工程后修正），并拷贝 `JGSourceBase.bundle` 构建产物；经根 `JGSourceBase.xcworkspace` 构建时由 Xcode 自动解析并先编译 `JGSourceBase` Target；`MBProgressHUD` 随 `JGSourceBase` Target 经 `Swift Package Manager` 引入并静态链接合入。修改 `JGSourceBase/` 源码后直接重新构建/运行 `JGSBaseLab` 即可生效，无需重建 `XCFramework`、无需执行 `pod install`；构建产物位于 `JGSBaseLab/.build/source/`
7. 模式专属图标与启动资源：各模式分别使用 `Assets.xcassets` 中的 `AppIcon-${type}.appiconset`、`LaunchLogo-${type}.imageset` 与 `Resources/LaunchScreen-${type}.storyboard`（`${type}` ∈ `Framework` / `Pod` / `SPM` / `Source`，与 `JGS_DEPENDENCY_MODE` 一致）；当前内容均复制自既有 `AppIcon` / `LaunchLogo`，后续可直接在对应 `appiconset` / `imageset` 内替换为各模式设计稿。构建配置通过 `ASSETCATALOG_COMPILER_APPICON_NAME=AppIcon-$(JGS_DEPENDENCY_MODE)` 与 Info.plist `UILaunchStoryboardName=LaunchScreen-$(JGS_DEPENDENCY_MODE)` 自动选择
8. 签名配置保护：脚本运行与构建验证（`JGSBaseLabUse.sh`、`JGSBuildXCFramework.sh`、`xcodebuild` 等）不得修改工程中已手动修改的证书、开发团队（`DEVELOPMENT_TEAM`）、描述文件（`PROVISIONING_PROFILE_SPECIFIER`）等签名配置；`JGSBaseLabUse.sh` 重新生成工程前应确认 `Dependencies/*.yml` 中的签名配置与工程内手动配置一致，避免重新生成时覆盖

> 受限环境排障：若 `xcodebuild` 解析本地 `Swift Package` 时报 `sandbox-exec: sandbox_apply: Operation not permitted`，可执行 `defaults write com.apple.dt.xcodebuild IDEPackageSupportDisableManifestSandbox -bool YES` 临时关闭 `xcodebuild` 的 `manifest` 沙箱（验证完成后可 `defaults delete com.apple.dt.xcodebuild IDEPackageSupportDisableManifestSandbox` 还原）。

## 文档

| 文档 | 说明 |
| --- | --- |
| [CHANGELOG](JGSourceBase/JGSourceBase.docc/CHANGELOG.md) | 版本更新记录 |
| [安全键盘设计说明](JGSourceBase/JGSSecurityKeyboard/README.md) | 键盘布局、输入加密方案、类结构说明 |
| [应用完整性校验](JGSourceBase/JGSIntegrityCheck/README.md) | 校验方案、脚本配置、黑白名单说明 |
| [完整性校验专利技术交底书](JGSourceBase/JGSIntegrityCheck/专利申请技术交底书.md) | 方案技术特征与实施步骤 |
| [LICENSE](JGSourceBase/JGSourceBase.docc/LICENSE.md) | MIT 开源协议 |

## 仓库开源地址

GitHub: [https://github.com/dengni8023/JGSourceBase](https://github.com/dengni8023/JGSourceBase)
OSChina: [https://gitee.com/dengni8023/JGSourceBase](https://gitee.com/dengni8023/JGSourceBase)

## `Swift` 混编处理

本工具组件使用了 `OC` 和 `Swift` 混编，针对纯 `OC` 项目，需要配置 `Bridging-Header`，否则编译报错，配置路径：

```
Target -> Build Setting -> Swift Compiler - General -> Objective-C Bridging Header
```

或者创建任意空 `Swift` 类文件，`Xcode` 将提示是否创建 `Bridge` 文件，选择是，`Xcode` 将自动创建并配置。

## License

`MIT`，详见 [LICENSE](JGSourceBase/JGSourceBase.docc/LICENSE.md)。
