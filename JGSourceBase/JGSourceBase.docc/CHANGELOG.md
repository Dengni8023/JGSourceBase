
# `JGSourceBase`版本更新记录

---
### V1.4.7 - 2026.12.13

本次为 `iOS 27` / `Xcode 27.2` 适配版本，重点解决折叠设备（`iPhone Duo`）及多场景（`UIScene`）下的兼容问题，最低适配版本统一为 `iOS 15.0`，最低支持 `Xcode 26.0`。

1. 最低部署版本统一为 `iOS 15.0`（不区分 `Xcode 26` / `Xcode 27`），最低支持 `Xcode 26.0`（`iOS 26 SDK`）；`JGSourceBase.h` 增加最低版本、最低 `Xcode` 版本编译期校验，不满足时直接 `#error` 提示。`Xcode 27` / `iOS 27` / 折叠设备（`iPhone Duo`）适配全部通过 SDK 版本（`__IPHONE_OS_VERSION_MAX_ALLOWED`）、`__has_include` 条件编译隔离，`Xcode 26` 下自动降级编译
2. `JGSDevice` 新增折叠设备（`iPhone Duo`）能力：`isFoldableDevice`、`isHingeAvailable`、`currentPosture`、`currentHingeStatus`、`currentHingeAngle`、`postureString`；新增 `JGSDevicePosture`、`JGSDeviceHingeStatus` 类型
3. `JGSDevice` 新增姿态监听：`startObservingPostureChanges`、`stopObservingPostureChanges`，折叠/展开、旋转、窗口尺寸变化时发送 `JGSDevicePostureDidChangeNotification`（`userInfo` 携带姿态、铰链状态、铰链角度）；铰链能力基于 `UIHingeInteraction`，以 SDK 版本、`__has_include` 条件编译与 `@available(iOS 27.1, *)` 多重保护，低版本 `Xcode` / 系统自动降级
4. 新增 `JGSDevice.deviceMachineIdentifier`：模拟器返回 `SIMULATOR_MODEL_IDENTIFIER`（如 `iPhone19,4`），真机返回 `uname().machine`；设备型号映射改为基于该标识，模拟器下可正确匹配
5. `JGSBaseUtils` 新增窗口、屏幕、方向安全取值接口：`JGSKeyWindow()`、`JGSDisplayScale()`、`JGSWindowSize()`、`JGSInterfaceOrientation()`、`JGSInterfaceOrientationIsPortrait()`、`JGSInterfaceOrientationIsLandscape()`；`JGSDeviceScale` 调整为指向 `JGSDisplayScale()`
6. 全面清理废弃 `API` 与多场景下不准确的取值方式：以 `JGSKeyWindow()` 替代 `UIApplication.keyWindow`、以 `JGSDisplayScale()` / `JGSWindowSize()` 替代 `UIScreen.mainScreen`、以 `JGSInterfaceOrientation()` 替代 `statusBarOrientation`、以 `sceneCaptureState` 替代 `UIScreen.isCaptured`、`JGSIsPadUI` 改用 `UIDevice.userInterfaceIdiom`；涉及安全键盘、`HUD`、`Toast`、`UIAlertController`、`UIImage` 等模块
7. 取消设备信息、安全区、是否全面屏、键盘尺寸、系统弹窗窗口等单例缓存，折叠/展开、转屏、多窗口切换后实时更新
8. `iOS` 设备清单更新：`iPhone 18 Pro`、`iPhone 18 Pro Max`、`iPhone Duo`、`iPad mini (A20 Pro)` 等已发布设备；资源文件同步重新加密
9. `Demo` 新增设备形态自适应方案（`Classes/Split/`）：折叠态、展开态竖屏、普通直板机使用单栏 UI，展开态横屏使用 `UISplitViewController` 左右分屏；新增分屏导航栏样式开关（顶部通栏 / 左右分别展示，`NSUserDefaults` 持久化），并适配 `UIScene` 生命周期与新 `UIWindowScene` 几何变化回调
10. `Demo` 单栏导航栏贴顶处理：折叠设备外屏状态栏为悬浮样式（`safeArea.top` 为 `0`、状态栏浮于右上），系统导航栏背景不延伸到屏幕顶端会露出一条空隙；按「导航栏顶部与 `safeArea.top` 的差值」用导航栏同色背景补齐，使外屏与普通直板机一致地从屏幕顶端展示导航栏，同时分屏仅在铰链完全展开时启用，避免外屏横屏误入分屏
11. 双 `Xcode` 支持：`Xcode 26.1`（`iOS 26.1 SDK`）与 `Xcode 27.2`（`iOS 27.2 SDK`）均可编译运行 `JGSourceBase` 与 `JGSourceBaseDemo`；`JGSInterfaceOrientation()` 改用 `effectiveGeometry.interfaceOrientation`（`iOS 16+`），`UIAlertController` 弹窗窗口优先挂载当前场景，`iOS 26` 起弃用的 `UIScreen.mainScreen` / `UIWindow.initWithFrame:` / `windowScene.interfaceOrientation` 均收敛至条件编译兜底分支并屏蔽弃用告警，适配事项见根目录 `README.md`
12. `JGSSecurityKeyboard` 适配调整：按 `iPhone`/`iPad`（含分屏窄窗口）与横竖屏推荐键盘内容高度并自适应按键尺寸，转屏、折叠/展开时通过 `UIKeyboardWillChangeFrameNotification` 与 `layoutSubviews` 兜底刷新高度与按键布局；`JGSKeyboardToolbar` 高度固定 `44pt`，`iOS 26+` 下按钮设置 `hidesSharedBackground` 隐藏系统共享背景气泡效果；修复安全输入框在切换 `secureTextEntry` 或安全输入状态下重建键盘时被系统重置内容的问题；`JGSBaseLab` S04 新增内容密文/明文展示开关（`secureTextEntry`），密文展示时逐字符加密开关生效、明文展示与系统键盘明文输入一致
13. 新增 `Swift Package Manager` / `XCFramework` 引入能力：仓库根目录新增 `Package.swift`（`binaryTarget` 指向 `JGSourceBaseSDK/JGSourceBase.xcframework`）；`JGSBaseLab/Tools/build_xcframework.sh` 构建 `device` + `simulator` 双切片 `XCFramework`（静态合入 `MBProgressHUD`、内嵌 `JGSourceBase.bundle`）；`JGSBaseUtils` 资源查找新增 `pathInResourceBundle:` 并兼容 `Framework` 内嵌 `bundle`、`SPM`、`Pod` 三种方式；`JGSBaseLab` 支持 `framework` / `pod` / `spm` / `source` 四种引入方式切换（`JGSBaseLab/Tools/use.sh` + `Dependencies` 依赖片段 + 各模式独立 `.build/<mode>` 目录；`source` 模式跨工程引用 `JGSourceBase.xcodeproj` 的 `JGSourceBase` Target 源码实时编译，便于调试库源码修改），`Bundle ID` 增加模式后缀，关于页新增「引入方式」展示。`JGSourceBase.podspec` 改为 `vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`（与 `Package.swift` 同一产物，静态合入 `MBProgressHUD`、内嵌 `JGSourceBase.bundle`、`ENABLE_USER_SCRIPT_SANDBOXING=NO`），不再支持 `subspec` 与源码 `Pod`，`pod 'JGSourceBase'` 一次引入全部模块

---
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
