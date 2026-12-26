
# `JGSourceBase`版本更新记录

---
### V1.4.7 - 2026.12.25

本次为 `iOS 27` / `Xcode 27.2` 适配版本，同时支持 `Xcode 26.1`（`iOS 26.1 SDK`）与 `Xcode 27.2`（`iOS 27.2 SDK`），重点解决折叠设备（`iPhone Duo`）及多场景（`UIScene`）下的兼容问题，并调整库的引入方式。最低适配版本提高为 `iOS 15.0`，最低支持 `Xcode 26.0`。

#### 升级说明（V1.4.6 → V1.4.7）

- **最低配置**：最低部署版本由 `iOS 13.0` 提高至 `iOS 15.0`；最低支持 `Xcode 26.0`（`iOS 26 SDK`），低于要求时 `JGSourceBase.h` 编译期直接 `#error`。
- **CocoaPods 调整**：改为预编译二进制 Pod，`vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，不再支持 `subspec` 与源码 Pod，仅支持 `pod 'JGSourceBase'` 全量引入；`MBProgressHUD` 已静态合入 `JGSourceBase.framework`，`JGSourceBase.bundle` 内嵌于 framework 内，消费端无需额外声明依赖。
- **新增引入方式**：提供 `Package.swift`（`binaryTarget` 指向同一 `XCFramework`）与 `XCFramework` 直接嵌入；`JGSBaseUtils` 资源查找兼容 Framework 内嵌 bundle / Pod / SPM 三种路径。
- **验证工程**：新增 `JGSBaseLab` 多功能验证工程，支持 `framework` / `pod` / `spm` / `source` 四种引入方式（默认 `source` 源码实时编译），各模式使用独立 Bundle ID、AppIcon 与启动资源。
- **兼容性**：除上述最低版本与 Pod 引入方式调整外，原有公开 API 基本保持兼容；新增窗口/屏幕/方向安全取值与折叠设备姿态接口，非折叠设备与低版本系统自动降级。

#### 新增与适配

1. **折叠设备基础能力**：`JGSDevice` 新增 `isFoldableDevice`、`isHingeAvailable`、`currentPosture`、`currentHingeStatus`、`currentHingeAngle`、`postureString` 及 `JGSDevicePosture`、`JGSDeviceHingeStatus` 类型；通过 `UIHingeInteraction`（`iOS 27.1+`）获取铰链状态与角度，以 SDK 版本、`__has_include` 条件编译与 `@available(iOS 27.1, *)` 多重保护，低版本自动降级
2. **姿态监听**：`JGSDevice` 新增 `startObservingPostureChanges`、`stopObservingPostureChanges`，折叠/展开、旋转、窗口尺寸变化时发送 `JGSDevicePostureDidChangeNotification`（`userInfo` 携带姿态、铰链状态、铰链角度）；姿态和窗口尺寸未变化时不重复发送
3. **设备标识与机型映射**：新增 `JGSDevice.deviceMachineIdentifier`（模拟器返回 `SIMULATOR_MODEL_IDENTIFIER`，真机返回 `uname().machine`）；设备型号映射改为基于该标识，模拟器下可正确匹配；设备清单补充 `iPhone 18 Pro`、`iPhone 18 Pro Max`、`iPhone Duo`、`iPad mini (A20 Pro)` 等已发布设备，资源文件同步重新加密
4. **多场景安全取值**：`JGSBaseUtils` 新增 `JGSKeyWindow()`、`JGSDisplayScale()`、`JGSWindowSize()`、`JGSInterfaceOrientation()`、`JGSInterfaceOrientationIsPortrait()`、`JGSInterfaceOrientationIsLandscape()`；`JGSDeviceScale` 调整为指向 `JGSDisplayScale()`，`JGSIsPadUI` 改用 `UIDevice.userInterfaceIdiom`
5. **双 `Xcode` 与最低版本校验**：`JGSourceBase.h` 增加 `iOS 15.0` 与 `Xcode 26.0` 编译期校验；`Xcode 26.1` 与 `Xcode 27.2` 均可编译运行；`iOS 27` / `iPhone Duo` 新 API 全部通过 SDK 版本与 `__has_include` 条件编译隔离，高版本特性在低版本系统运行时自动回退

#### 修复与优化

6. **废弃 API 清理**：以 `JGSKeyWindow()` 替代 `UIApplication.keyWindow`、以 `JGSDisplayScale()` / `JGSWindowSize()` 替代 `UIScreen.mainScreen`、以 `JGSInterfaceOrientation()` 替代 `statusBarOrientation`、以 `sceneCaptureState` 替代 `UIScreen.isCaptured`；涉及安全键盘、HUD、Toast、`UIAlertController`、`UIImage` 等模块；`UIAlertController` 弹窗窗口优先挂载当前场景
7. **去缓存实时取值**：取消设备信息、安全区、是否全面屏、键盘尺寸、系统弹窗窗口等单例缓存，折叠/展开、转屏、多窗口切换后实时更新
8. **安全键盘尺寸与显示适配**：按 `iPhone` / `iPad`（含分屏窄窗口）与横竖屏推荐键盘内容高度并自适应按键尺寸，转屏、折叠/展开时通过 `UIKeyboardWillChangeFrameNotification` 与 `layoutSubviews` 兜底刷新高度与按键布局；`JGSKeyboardToolbar` 高度固定 `44pt`，`iOS 26+` 下按钮设置 `hidesSharedBackground` 隐藏系统共享背景气泡效果
9. **安全输入修复**：修复安全输入框在切换 `secureTextEntry` 或安全输入状态下重建键盘时被系统重置内容的问题；修复键盘顶部工具完成按钮标题显示及初始化问题；`JGSBaseLab` S04 新增内容密文/明文展示开关（`secureTextEntry`），密文展示时逐字符加密开关生效，明文展示与系统键盘明文输入一致
10. **Xcode 26.4 私有 API 检查适配**：`JGSReachability` 移除 `#import <netinet6/in6.h>`，避免 Xcode 26.4 私有 API 检查问题
11. **基础扩展优化**：`Array.jg_object` 合并转换逻辑，统一支持直接类型转换与 `JGSTransformable` 转换；`JGSJSON`、`Data` 摘要计算、`JGSRSAEncryption` 等细节优化

#### 工程 / 示例 / 分发

12. **`XCFramework` 构建与 SPM 支持**：新增 `Package.swift`（`binaryTarget(path: "JGSourceBaseSDK/JGSourceBase.xcframework")`）与 `JGSScripts/JGSBuildXCFramework.sh`；产出 `ios-arm64` + `ios-arm64_x86_64-simulator` 双切片，`MBProgressHUD` 通过 `Swift Package Manager` 引入（`JGSourceBase.xcodeproj` 远程包 + `Package.resolved` 锁定 `1.4.0`）并静态链接合入、内嵌 `JGSourceBase.bundle`、开启 `BUILD_LIBRARY_FOR_DISTRIBUTION=YES`；`JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo` 记录构建 `Xcode`、`SDK` 与 `JGSourceBase` 目录文件 `SOURCE_HASH`，`JGSBaseLabUse.sh` 在 `Xcode` 或源码 Hash 变化时自动重建
13. **`JGSourceBase.podspec` 二进制化**：仅保留 `vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，移除全部 `subspec`、`source_files`、`resource_bundles`、`script_phase` 与 `MBProgressHUD` 依赖，仅保留 `ENABLE_USER_SCRIPT_SANDBOXING=NO`
14. **`JGSBaseLab` 多功能验证工程**：支持 `framework` / `pod` / `spm` / `source` 四种引入方式（默认 `source`，统一入口 `JGSScripts/JGSBaseLabUse.sh [mode]`），业务代码统一 `import JGSourceBase`；`Dependencies/{base,framework,pod,spm,source}.yml` 拆分工程配置，各模式仅隔离 `DerivedData` 于 `JGSBaseLab/.build/<mode>/`；`JGSBaseLab/JGSBaseLab.xcodeproj` 添加到根 `JGSourceBase.xcworkspace` 统一管理（与根 `JGSourceBase.xcodeproj`、根 `Pods.xcodeproj` 共用同一 Workspace）；`pod` 模式由脚本在根 `Podfile` 追加 `JGSBaseLab` target 并在仓库根目录执行 `pod install`（切换其它模式自动移除并清理）；`source` 模式不使用子工程 `projectReferences`，改为在 Link Binary With Libraries 中链接根 Workspace 下 `JGSourceBase` Target 的构建产物 `JGSourceBase.framework`（`BUILT_PRODUCTS_DIR`）并拷贝 `JGSourceBase.bundle` 构建产物；各模式使用独立 `Bundle ID`、`AppIcon-${type}`、`LaunchLogo-${type}`、`LaunchScreen-${type}.storyboard`，关于页（V05）新增「引入方式」只读展示
15. **`JGSourceBaseDemo` 自适应布局**：新增 `Classes/Split/` 左右分屏方案，折叠态、展开态竖屏与普通直板机使用单栏 UI，展开态横屏使用 `UISplitViewController`；新增分屏导航栏样式开关（顶部通栏 / 左右分别展示，`NSUserDefaults` 持久化）；适配 `UIScene` 生命周期与新 `UIWindowScene` 几何变化回调；单栏导航栏贴顶处理解决折叠设备外屏悬浮状态栏区域露底问题，分屏仅在铰链完全展开时启用，避免外屏横屏误入分屏
16. **`UIImageView` 未知格式图片加载**：`JGSCategory` 新增 `UIImageView+JGSBase`（`jg_setImageWithData:` / `jg_setImageWithURL:`，支持占位图与完成回调）：自动识别 `GIF` 逐帧播放动画，普通图片静态展示；基于系统 `ImageIO` 按需解码帧（缓存上限 `16MB`）与 `CADisplayLink` 驱动，视图移出窗口自动暂停、回到窗口自动恢复；`URL` 支持 `file` / `http` / `https` 异步加载并自动取消旧请求；`JGSourceBaseDemo` 的 `HUD` `GIF` 示例改用该接口，移除 Demo 内 `JGSGIFImageView` 与 `SDWebImage` 依赖
17. **构建入口与脚本统一**：`JGSourceBase.xcodeproj` 新增 `BuildFramework` Aggregate Target 与共享 Scheme，Run Script 执行 `JGSScripts/JGSBuildXCFramework.sh` 生成 `JGSourceBaseSDK/JGSourceBase.xcframework`；原 `JGSBaseLab/Tools/*.sh` 与仓库根 `PodInstall.sh` 统一迁移至 `JGSScripts/` 并按功能/目标重命名（`JGSBuildXCFramework.sh`、`JGSBaseLabUse.sh`、`JGSBaseLabUpdateVersionXcconfig.sh`、`JGSBaseLabUpdateInfoPlistVersion.sh`、`JGSBaseLabIntegrityCheckAfterCompile.sh`、`JGSPodInstall.sh`），各构建阶段与文档引用同步更新

### V1.4.6 - 2026.03.18

1. `iOS`最低支持版本升级为`13.0`
2. `Log`日志功能优化调整
3. `String`扩展新增字符串截取方法
4. `iOS`设备型号映射新增最新发布设备
5. `DispatchQueue`扩展`dispatch_once`接口
6. `Base64`编解码优化
7. `Data`扩展`Hash`系列、`hex`方法

---
### V1.4.5 - 2025.04.02

1. `Info.plist`校验不用过记录存储数据类型错误问题
2. `Method_Swizzing`导致系统表情键盘搜索表情死循环问题修复
3. `JGSJSON`优化，`Xcode16.3`范型问题优化

---
### V1.4.4 - 2024.10.12

1. `window`、`topViewController`获取优化
2. 安全键盘缺陷修复
3. 多巴胺越狱检测完善
4. 便捷数据获取、转换功能优化
5. 应用完整性校验`Plist`编码问题修复
6. `iPhone16`设备清单

---
### V1.4.3 - 2024.03.29

1. `Privacy`隐私数据API使用说明配置，配置参考：[所有开发者注意，苹果审核策略有变](https://juejin.cn/post/7267091810379759676)
2. `iOS`最低支持版本升级为`12.0`
3. `JSON`转对象前判断其实字符是否为标准`JSON`起始字符"`{`"或"`[`"

---
### V1.4.2 - 2023.09.25

1. `JGSJSON`基础类型转换功能
2. `iPhone15`设备`Model`映射
3. `iOS`设备映射仅使用本地资源文件

---
### V1.4.1 - 2022.11.16

1. 【FIX】修复`UITextView`无法接受`UIScrollViewDelegate`代理方法问题

---
### V1.4.0 - 2022.11.12

1. 安全键盘支持外接键盘
2. `iOS`设备清单支持在线更新功能
3. `RSA`加解密功能完善

---
### V1.3.1 - 2022.06.18

1. 应用完整性资源文件校验功能及脚本支持
2. 安全键盘功能优化
3. `iOS`设备清单资源文件加密
4. 增加`JGSourceBase.bundle`资源文件

---
### V1.3.0 - 2022.02.21

1. 字母、符号键盘支持随机布局
2. 键盘布局控制逻辑优化，有输入框属性修改为自定义键盘属性
3. `UITextView`输入支持安全键盘

---
### V1.2.2.1 - 2021.12.26

安全键盘内存逐字符加密默认处理方式修改

1. 默认使用`AES`对输入内容进行整体加密，输入变化时，重新对输入整体字符串加密一次
2. 逐字符加密在输入变化时，重新对每个输入字符加密一次

---
### V1.2.2 - 2021.12.21

1. 键盘转屏通知监听优化
2. 键盘输入内容支持逐字符加密，原生系统接口`textField.text`返回"`•`"掩码，`textField.jg_securityOriginText`返回输入原始内容

---
### V1.2.1 - 2021.12.01

安全键盘功能完善

1. 增加身份证输入专用数字键盘
2. `iPad`布局优化
3. 支持横竖屏切换
4. 键盘生命周期优化

---
### V1.2.0 - 2021.05.20

1. 安全键盘功能完善，禁止复制、粘贴
2. `Log`日志功能优化
3. 常用基础类功能扩展完善

---
### V1.1.0 - 2019.06.05

1. 添加自定义键盘

---
### V1.0.2 - 2019.05.12

1. `URL`处理方法整理
2. `JSON`解析移除不常用方法
3. `Toast`默认样式配置`bug`处理

---
### V1.0.1 - 2019.04.17

1. `UIViewController+JGSAlertController`方法参数命名与`JGSAlertController`保持一致
2. `HUD`功能模块整理

---
### V1.0.0 - 2019.03.28

`JGSourceCode`通用定义、功能模块。`iOS`项目常用功能，系统`UIAlertController`便捷方法封装(原项目：`JGActionSheetAlert`/`JGAlertController`)，`Reachability`网络状态监听(原项目：`JGNetworkReachability`)，`Loading HUD`显示，`Toast`显示。功能包括：

* `Base`
	
	1. 常用宏定义、常用警告消除、`SwizzledMethod`的严谨实现
	2. 通用日志控制功能
	3. 字符串、`URL`常用方法
	4. `Block`循环引用常用定义`weak`、`strong`快捷处理
	5. `NSDictionary`便捷取指定类型值方法
	6. `NSJSONSerialization`便捷方法封装
	7. `UIColor`便捷方法封装
	
* `AlertController`

	1. `UIAlertController`便捷方法封装
	
	* 原项目：[JGActionSheetAlert](https://github.com/dengni8023/JGActionSheetAlert.git)
	* 原项目：[JGAlertController](https://github.com/dengni8023/JGAlertController.git)
	 
* `Reachability`
	
	1. 网络状态获取、监听，支持多监听者
	
	* 原项目：[JGNetworkReachability](https://github.com/dengni8023/JGNetworkReachability.git)
	    
	
* `LoadingHUD`
	   
	1. 显示`Loading HUD`方法封装
	
* `Toast`

	1. 显示`Toast`

---
### V0.1.0 - 2018.06.24

* 常用功能修改

	1. 常用功能合并整理，增加`UIColor`相关功能
	2. 增加`Dictionary`兼容取值功能
	3. 增加`NSString`转`URL`、`URL`编码相关功能
	4. 增加`NSURL`查询参数功能
	
* 对象增加分类

	1. 增加合法`JSON`对象快捷获取`JSON`的功能
	2. 增加对象转换为字典功能

---
### V0.0.5 - 2018.06.12

1. 功能模块拆分
2. `Weak`、`Strong`处理优化
3. 前缀`JG`修改为`JGSC`

---
### V0.0.4 - 2018.04.27

1. `Xcode9.3` `log`类型警告处理

---

### V0.0.3 - 2018.03.16

1. `Log`结束不换行
2. `Demo`修改

---
### V0.0.2 - 2017.11.27

1. 头文件引用方式优化

---
### V0.0.1 - 2017.11.24

`JGSourceCode`通用定义、功能模块，功能包括：

1. 通用日志控制模式
2. 通用重用标示快速定义
3. `Bock`循环引用常用定义`weak`、`strong`快捷处理

---
