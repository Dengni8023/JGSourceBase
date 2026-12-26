# JGSBase Lab 产品需求文档（PRD）

> 副标题：JGSourceBase 功能验证与体验应用  
> 文档版本：v1.0 ｜ 日期：2026-12-16 ｜ 状态：可实施 ｜ 适用阶段：设计、AI 编码、测试、上架

| 项目 | 取值 |
| --- | --- |
| 应用名称 | JGSBase Lab（中文显示名：JGSBase 实验室） |
| Bundle ID | `com.meijigao.JGSourceBaseLab-$(JGS_DEPENDENCY_MODE)`（`Framework` / `Pod` / `SPM`） |
| 平台 | iOS（iPhone、iPad，含 iPhone Duo 折叠设备） |
| 兼容性 | iOS 15.0+；Xcode 26.1 / 27.2 |
| 依赖基线 | JGSourceBase 1.4.7（支持四种引入方式：Framework XCFramework / 本地 Pod `:path`（`vendored_frameworks` -> `JGSourceBaseSDK/JGSourceBase.xcframework`，不再支持 `subspec`） / 本地 Swift Package `binaryTarget` / 源码编译 Framework（跨工程引用 `JGSourceBase.xcodeproj` 的 `JGSourceBase` Target）） |
| 技术栈 | Swift + UIKit（纯代码 UI）、XcodeGen、CocoaPods / Swift Package Manager |
| 分发方式 | App Store 免费下载，无内购、无广告、无账号 |
| 配套工程 | `JGSourceBaseDemo`（开发调试用，本 App 独立成工程） |

---

## 1. 产品概述

### 1.1 背景与问题

`JGSourceBase` 已具备 10 个子模块：Base、Category、DataStorage、Device、Encryption、HUD、IntegrityCheck、JSON、Reachability、SecurityKeyboard，覆盖设备信息与折叠设备适配、应用完整性校验、安全键盘、加解密、网络监听等能力。现有能力仅通过 `JGSourceBaseDemo` 在开发环境演示，存在三个问题：

1. **不可分发**：Demo 不能上架，无法让外部开发者、测试人员直接在真机上体验与回归。
2. **无验证闭环**：Demo 页面只展示效果，不记录「预期 / 实际 / 是否通过」，无法形成可追溯的验证报告。
3. **新形态适配需人工盯**：折叠设备（iPhone Duo）展开/折叠、多窗口、分屏导航等场景，缺少可重复执行的布局断言。

### 1.2 产品定位

**JGSBase Lab 是 JGSourceBase 的官方配套「功能实验室 + 自检工具」。** 它把库内 10 个子模块变成可点击、可观察、可验证的离线实验室，内置 67 条验证用例，一键回归并导出报告，同时作为 iPad / iPhone Duo 自适应布局的参考实现。

一句话：**打开就能看、点了就能验、验完能出报告。**

### 1.3 产品目标

| 编号 | 目标 | 度量 |
| --- | --- | --- |
| G1 | 模块全量覆盖 | 10 个子模块均有独立功能页，页面数 ≥ 25 |
| G2 | 验证可闭环 | 内置 67 条用例：自动断言 52、UI 自动化 9、手动确认 6；支持一键全量运行与报告导出 |
| G3 | 形态适配正确 | iPhone / iPad / iPhone Duo（折叠、展开横竖屏）、分屏、Stage Manager 窄窗口、深色模式全部通过验收清单 |
| G4 | 可上架 | 无账号、无联网上传、无第三方统计 SDK；隐私标签为「不收集数据」；通过 App Review |
| G5 | 可扩展 | 新增能力只需「注册页面 + 注册用例」两步，不改导航与框架代码 |

### 1.4 非目标（本版本不做）

- 不做服务端、账号体系、云同步、内购、广告、推送。
- 不集成 NFC、蓝牙等硬件能力（不属于 JGSourceBase 范围）。
- 不做设备清单在线更新（仅使用库内置加密资源 `JGSiOSDeviceList.json.sec`）。
- 不替代 `JGSourceBaseDemo` 开发工程，不提供动态下发代码或热更新。
- 不做远程崩溃上报、埋点统计、A/B 实验。

### 1.5 目标用户与核心场景

| 用户 | 场景 | 关键诉求 |
| --- | --- | --- |
| iOS 开发者 | 评估 JGSourceBase 是否满足项目需求；对照查看 API 实际效果 | 免配置、打开即用、效果直观 |
| QA / 测试 | 新系统版本、新机型回归；确认 10 个模块功能正常 | 一键运行、用例可追溯、报告可分享 |
| 技术负责人 | 在真机上验证折叠设备适配、完整性校验、安全键盘 | 结论明确、可留档 |
| App 审核人员 | 理解应用用途与加密演示范围 | 功能完整、无隐藏行为、审核备注清晰 |

---

## 2. 版本基线、术语与约束

### 2.1 版本基线

| 项目 | 要求 |
| --- | --- |
| 编译工具 | Xcode 27.2 及以上 |
| 最低部署版本 | iOS 15.0（所有 Target 统一） |
| 设备家族 | iPhone、iPad（`TARGETED_DEVICE_FAMILY = 1,2`） |
| 方向 | iPhone 支持竖屏 + 横屏（需演示旋转/姿态切换）；iPad 支持全部方向与多窗口 |
| 库版本 | JGSourceBase ≥ 1.4.7，运行时读取 `[JGSDevice appInfo]` / 库版本展示 |
| 语言 | 简体中文（主）、英文（次）；界面文案全部走本地化文件 |

### 2.2 术语

| 术语 | 含义 |
| --- | --- |
| 单栏 | 每个 Tab 仅一列内容，列表页点击后 push 进入详情页 |
| 分屏（等分） | 每个 Tab 内左右两列各占 50% 宽度，左列功能菜单、右列详情 |
| 全屏切换 / 仅右列 push | 分屏模式下下一级页面的两种呈现（开关 `LabSettings.fullScreenSecondary`）：开 = push 到 Tab 外层导航控制器全屏覆盖左右两列；关 = 仅在右列独立导航栈 `JGSRightColumnNavigationController` 内 push，左列列表保持可见 |
| 通栏导航栏 | 分屏时顶部只有一条横跨左右两列的导航栏，不是两列各自一条 |
| 折叠态 | iPhone Duo 外屏（合盖）状态，`JGSDevicePostureFolded` |
| 展开态 | iPhone Duo 内屏状态，`JGSDevicePostureExpandedPortrait` / `JGSDevicePostureExpandedLandscape` |
| 紧凑宽度 / 常规宽度 | `UITraitCollection.horizontalSizeClass` 的 `.compact` / `.regular` |
| 用例 | 一条可执行的验证项，有编号、类型、预期结果与判定逻辑 |
| 报告 | 一次验证运行的完整结果快照，可导出 JSON / Markdown |

### 2.3 全局硬约束（开发必须遵守）

1. 只使用公开 API；不得使用私有 API、动态代码下发、Jailbreak 绕过逻辑。
2. 不请求任何系统敏感权限（无相机、麦克风、定位、通讯录、相册、通知、ATT）；不读取 IDFA/IDFV 用于追踪。
3. 除 `JGSourceBase`（其内部静态合入 `MBProgressHUD`，根 `JGSourceBase.xcodeproj` 通过 `Swift Package Manager` 引入 `MBProgressHUD`）外，不引入其他第三方依赖。
4. 所有窗口、屏幕、方向、安全区取值使用 `JGSKeyWindow()`、`JGSWindowSize()`、`JGSDisplayScale()`、`JGSInterfaceOrientation()`、`JGSDevice.safeAreaInsets`，禁止 `UIScreen.mainScreen`、`UIApplication.keyWindow`、`statusBarOrientation`。
5. 设备信息、安全区、键盘尺寸不做单例缓存，姿态/尺寸变化后实时取值。
6. 禁止在 UI 线程做文件 Hash、大文件加解密等耗时操作。
7. 脚本运行与构建验证过程不得修改工程中已手动修改的签名配置（证书 `CODE_SIGN_IDENTITY`、开发团队 `DEVELOPMENT_TEAM`、描述文件 `PROVISIONING_PROFILE_SPECIFIER`、授权文件 `CODE_SIGN_ENTITLEMENTS` 等）；验证仅执行普通构建，保持手动签名配置原样。

---

## 3. 信息架构

### 3.1 顶部层级

`JGSMainTabBarController`（自定义 Tab 容器：管理 5 个 `UINavigationController` 子控制器 + 自绘底部栏 `JGSBottomTabBarView`）固定 5 个 Tab，底部展示，顺序如下：

| 顺序 | Tab 名称 | SF Symbol | 覆盖模块 | 页面数 | 用例数 |
| --- | --- | --- | --- | --- | --- |
| 1 | 设备 | `iphone` | Device、Reachability | 6 | 15（DEV + 网络） |
| 2 | 界面 | `rectangle.on.rectangle` | HUD、Category（UI/字符串/URL） | 4 | 10 |
| 3 | 安全 | `lock.shield` | Encryption、SecurityKeyboard、IntegrityCheck | 5 | 17 |
| 4 | 基础 | `shippingbox` | Base、Category（NS 集合/Data/Date）、DataStorage、JSON | 5 | 16 |
| 5 | 实验室 | `flask` | 验证中心、报告、设置 | 5 | 9（ADP） |

Tab 标题不使用大标题；选中色为品牌主色 `brandPrimary`（浅色 `#2563EB` / 深色 `#38BDF8`），未选中为次级文字色 `textTertiary`。

### 3.2 页面清单（共 25 页）

**设备 Tab**

| 页码 | 页面 | 主用例 |
| --- | --- | --- |
| D01 | 设备概览 | DEV-01 ~ DEV-05 |
| D02 | 机型识别 | DEV-01、DEV-02、DEV-03 |
| D03 | 姿态与折叠 | DEV-07、DEV-08、DEV-09 |
| D04 | 窗口与安全区 | DEV-05、DEV-06 |
| D05 | 环境检测 | DEV-10、DEV-11、DEV-14 |
| D06 | 网络与可达性 | DEV-12、DEV-13、DEV-15 |

**界面 Tab**

| 页码 | 页面 | 主用例 |
| --- | --- | --- |
| U01 | HUD 实验室（Loading / Toast） | UI-01 ~ UI-05 |
| U02 | 弹窗实验室（Alert） | UI-06 |
| U03 | 字符串与 URL | UI-07、UI-08 |
| U04 | 颜色与图片 | UI-09、UI-10 |

**安全 Tab**

| 页码 | 页面 | 主用例 |
| --- | --- | --- |
| S01 | AES 加解密 | SEC-01 ~ SEC-06 |
| S02 | RSA 加解密与签名 | SEC-07、SEC-08 |
| S03 | Hash 与 Base64 | SEC-09、SEC-10 |
| S04 | 安全键盘 | SEC-11 ~ SEC-14 |
| S05 | 完整性校验 | SEC-15 ~ SEC-17 |

**基础 Tab**

| 页码 | 页面 | 主用例 |
| --- | --- | --- |
| B01 | Keychain 存取 | BASE-01 ~ BASE-03 |
| B02 | UserDefaults | BASE-04、BASE-05 |
| B03 | JSON 转换 | BASE-06 ~ BASE-09 |
| B04 | 集合与数据扩展 | BASE-10 ~ BASE-13 |
| B05 | 日志与文件 | BASE-14 ~ BASE-16 |

**实验室 Tab**

| 页码 | 页面 | 说明 |
| --- | --- | --- |
| V01 | 验证中心 | 总通过率、分组列表、一键运行、最近报告 |
| V02 | 用例详情 | 单条用例步骤、预期、实际、结果、重跑 |
| V03 | 报告详情与导出 | 报告明细、导出 JSON / Markdown、系统分享 |
| V04 | 设置 | 外观、日志配置、重置演示数据 |
| V05 | 关于 | 应用与库版本、开源许可、隐私说明 |

> 编号约定：`DEV` 设备、`UI` 界面、`SEC` 安全、`BASE` 基础、`ADP` 适配（ADP 用例在 V01 中以「布局与适配」分组展示，不占独立页面）。

---

## 4. 全局 UI 与适配规范（核心章节）

### 4.1 设计语言

**风格**：干净、扁平、克制的科技感；深色为品牌主场，浅色为完整对应主题。禁止拟物、重阴影、大面积渐变文字。

**色彩 Token**（以更新后的应用图标为源：深海军蓝底 `#0A1238` 上的青色霓虹电路环 `#7CE8FF` 与洋红/紫色走线 `#D946EF`，中央为发光的青色「JG」标识；深色为品牌主场，浅色为对应的冷调蓝紫主题）

| Token | 浅色 | 深色 | 用途 |
| --- | --- | --- | --- |
| `bgCanvas` | `#F3F6FF` | `#050A1E` | 页面背景 |
| `bgCard` | `#FFFFFF` | `#0C1433` | 卡片/列表分组背景 |
| `bgElevated` | `#FFFFFF` | `#141E4A` | 弹层、输入框 |
| `brandPrimary` | `#2563EB` | `#38BDF8` | 主按钮、选中态、链接、TabBar 选中 |
| `brandSecondary` | `#7C3AED` | `#C084FC` | 渐变终点、强调图表 |
| `onPrimary` | `#FFFFFF` | `#04101F` | 品牌主色填充上的前景文字/图标 |
| `brandGradient` | `#22D3EE → #7C3AED`（135°） | 同左 | 品牌头图、图标块、空态插图 |
| `bgHero` | `#0A1238` | `#0A1238` | 品牌头图底色、启动页背景 |
| `heroTextPrimary` | `#EAF7FF` | `#EAF7FF` | 头图主文字 |
| `heroTextSecondary` | `#B9D8F8` | `#B9D8F8` | 头图次级文字 |
| `heroTextTertiary` | `#8FB3DA` | `#8FB3DA` | 头图弱提示 |
| `heroGradientAccent` | `#7C3AED`（62%） | `#7C3AED`（62%） | 头图渐变强调角 |
| `textPrimary` | `#0B1638` | `#EAF4FF` | 正文、标题 |
| `textSecondary` | `#47597E` | `#A9C4E8` | 说明、副标题 |
| `textTertiary` | `#8493B0` | `#6E88B5` | 占位符、弱提示 |
| `separator` | `#DCE4F5` | `#1D2B58` | 分割线、描边 |
| `statePass` | `#15803D` | `#4ADE80` | 验证通过 |
| `stateFail` | `#DC2626` | `#F87171` | 验证失败 |
| `statePending` | `#B45309` | `#FBBF24` | 待确认、运行中、跳过 |
| `navBackground` | `#FFFFFF` | `#071026` | 导航栏不透明背景（含状态栏补齐） |
| `tabBarBackground` | `#FFFFFF` | `#0C1433` | 自绘底部 TabBar 背景 |

**字体与字号**：系统字体（SF Pro）；页面标题 17 Semibold（inline）；分组标题 13 Medium 大写；正文 15 Regular；辅助说明 13；数字/哈希/密钥用等宽字体（`.monospaced`）12；最小可读字号不低于 11。支持 Dynamic Type，至少覆盖 XS ~ XXL 不破版。

**空间与形状**：4pt 基准栅格；页面水平边距 iPhone 16、iPad 24；卡片圆角 12；控件圆角 10；卡片内边距 16；分组间距 16；最小点击区域 44×44；分割线 0.5pt。

**通用页面结构**（所有功能详情页统一）：

1. 顶部说明区：一句话功能介绍 + 对应库模块标签（如「JGSourceBase/Device」）。
2. 功能演示区：一个或多个 `JGSCard`，内含输入控件、操作按钮、结果展示；结果区实时更新。
3. 关联验证区：列出该页用例编号与最近结果，提供「运行本页用例」按钮。
4. 底部留白 ≥ 24pt，适配底部 TabBar 安全区。

**通用组件**：`JGSCard`、`JGSKeyValueRow`（键值对，支持长文本换行与复制）、`JGSResultBanner`（通过/失败/待确认）、`JGSPassRateRing`（环形通过率）、`JGSStatusBadge`、`JGSMonoTextView`、`JGSSectionHeader`、`JGSEmptyState`、`JGSPrimaryButton`。

### 4.2 设备形态与布局矩阵

布局判定条件（运行时，`JGSAdaptiveTabController.usesSplitLayout`）：

```
horizontalSizeClass == .regular
&& !(JGSDevice.isFoldableDevice && JGSDevice.currentPosture == JGSDevicePostureFolded)
&& JGSWindowSize().width >= 600
&& ( !(JGSDevice.isFoldableDevice && JGSWindowSize().height > JGSWindowSize().width)
     || LabSettings.duoPortraitSplit )
```

> 即：常规宽度 + 窗口宽度 ≥ 600pt + 非折叠态；若为可折叠设备（iPhone Duo）展开态竖屏（窗口高 > 宽），还需 `LabSettings.duoPortraitSplit == true` 才使用左右分屏，否则降级为单栏。iPhone Duo 展开态横屏始终左右分屏，不受该开关影响。

| # | 设备/形态 | 判定要点 | 页面布局 | 顶部导航 | 底部 TabBar |
| --- | --- | --- | --- | --- | --- |
| 1 | iPhone 直板机 竖屏/横屏 | 紧凑宽度 | 单栏，列表 push 详情 | 单条标准导航栏（不受顶栏开关影响） | 一级页底部通栏展示；进入次级页隐藏 |
| 2 | iPhone Duo 折叠态（外屏） | `isFoldableDevice && posture == Folded` | 单栏 | 贴顶导航栏（补齐悬浮状态栏空隙） | 同 1（一级页展示，次级页隐藏） |
| 3 | iPhone Duo 展开态·横屏 | 常规宽度且窗口宽 ≥ 600pt，窗口宽 ≥ 高 | **左右 50/50 等分分屏（恒分屏，不受竖屏分屏开关影响）** | 默认通栏单条；可切左右独立两条（§4.4 开关） | 默认底部通栏；可切仅左列底部（§4.3 开关） |
| 4 | iPhone Duo 展开态·竖屏 | 常规宽度且窗口宽 ≥ 600pt，窗口高 > 宽 | 开关「iPhone Duo 竖屏左右分屏」（`duoPortraitSplit`）开 = **左右 50/50 等分分屏**（默认）；关 = 降级**单栏**（列表 → 详情 push） | 分屏时同 3；单栏时为单条标准导航栏（不受顶栏开关影响） | 分屏时同 3；单栏时按单栏规则：一级页显示、次级页隐藏 |
| 5 | iPhone Duo 展开态但宽度不足 600pt | 见判定条件 | 单栏 | 标准导航栏 | 同 1（一级页展示，次级页隐藏） |
| 6 | iPad 全屏（竖/横） | 常规宽度 | **左右 50/50 等分分屏** | 默认通栏单条；可切左右独立两条（§4.4 开关） | 默认底部通栏；可切仅左列底部（§4.3 开关） |
| 7 | iPad 多任务窄窗口 / Slide Over | 紧凑宽度或宽 < 600pt | 单栏 | 标准导航栏 | 同 1（一级页展示，次级页隐藏） |
| 8 | 任意设备深色模式 | `userInterfaceStyle == .dark` | 同对应形态 | 导航栏/TabBar 背景用主题色，不透明 | 同左 |

> 分屏与否只看「宽度 + 是否折叠 + Duo 展开竖屏开关」，与设备型号解耦；新增折叠设备无需改代码。V04 设置共四项独立开关（持久化，默认均开启）：顶部通栏导航（`unifiedTopNavigation`，§4.4）、底部通栏 TabBar（`fullWidthTabBar`，§4.3）、iPhone Duo 竖屏左右分屏（`duoPortraitSplit`，仅 Duo 展开态竖屏生效，关闭后该形态降级单栏；横屏、折叠态外屏与其他设备不受影响）、次级页全屏切换（`fullScreenSecondary`，仅分屏布局生效，开 = 全屏 push 下一级页面，关 = 仅右列 push，§4.4）。上述开关（含运行偏好 `autoObservePosture`、`includeManualHint`，日志总开关 `isEnabled` 与 `useNSLog`，D03 姿态监听开关，均属 UISwitch 类开关设置）持久化到 `UserDefaults`，应用重启后保持；除此之外的点击状态（`selectedTabIndex`、各 Tab 最近选中页、外观分段、日志模式/级别/长度限制/截断方式）一律不落盘，仅当前会话生效，应用重启后回到默认值（详见 §4.5、§5.4、§5.5）。

### 4.3 底部 TabBar 规范

**呈现开关**：V04 提供「底部通栏 TabBar」开关（`LabSettings.fullWidthTabBar`，持久化，默认开）：
- **开（默认，通栏）**：分屏时 TabBar 横跨整屏底部（宽度 = 窗口宽度）。
- **关（仅左列）**：分屏时 TabBar 仅展示在左列底部（宽度 = 左列宽度，即窗口宽度 50%），右侧详情区使用完整高度、不预留 TabBar 空间。

**可见性规则**（「一级页」= 某 Tab 的功能列表根页；「次级页」= 由列表 push 的详情页，以及页面内再 push 的下一级页面；按 §4.4 分为**全屏 push**（`fullScreenSecondary == true`，覆盖左右两列）与**仅右列 push**（`fullScreenSecondary == false`，仅在右列独立导航栈内 push）两类）：

| 布局 | 底部通栏开关 | 一级页（Tab 根页 / 分屏左列列表） | 次级页（全屏 push） | 次级页（仅右列 push） |
| --- | --- | --- | --- | --- |
| 单栏（不左右分屏） | 任意 | 底部展示（整屏宽度） | **隐藏** | 不适用（单栏不受 `fullScreenSecondary` 影响） |
| 左右分屏 | 开（通栏） | 底部通栏展示 | 保持通栏展示 | **保持通栏展示**（不隐藏） |
| 左右分屏 | 关（仅左列） | 仅在左列底部展示（宽度 = 左列宽度） | **隐藏** | **仍仅在左列底部展示**（宽度 = 左列宽度，不因右列 push 隐藏） |

**仅右列 push 对 TabBar 的影响**（`LabSettings.fullScreenSecondary == false` 且当前为分屏布局）：右侧列拥有独立导航栈 `JGSRightColumnNavigationController`，在右列内 push 下一级页面时该 Tab 在左列仍处于一级页（左列列表根页未被 push），**右列独立 push 不改变 Tab 一级页状态**：
- 底部通栏开关开：TabBar 保持通栏可见，不因右列 push 隐藏；
- 底部通栏开关关（仅左列）：TabBar 仍仅在左列底部可见（宽度 = 左列宽度），不因右列 push 隐藏；右列下一级页面使用完整高度、不预留 TabBar 空间。

**全屏切换**（`LabSettings.fullScreenSecondary == true`，默认）：下一级页面仍 push 到 Tab 外层 `UINavigationController`，覆盖左右两列；TabBar 按上表「次级页（全屏 push）」规则处理——通栏模式保持可见，仅左列模式隐藏、返回后恢复。

1. TabBar 始终停靠底部，不转换为侧边栏或顶部标签：iPadOS 18+/27 的系统 `UITabBarController` 即使在 `.tabBar` 模式下仍将标签栏渲染在顶部（实测）；因此应用**不继承、不使用系统 TabBar**，由 `JGSMainTabBarController` 管理 5 个子导航控制器并叠加自绘 `JGSBottomTabBarView`（内容高度 56pt + 底部安全区）。
2. **单栏规则**：仅 Tab 一级页面底部展示；点击列表行进入详情页（次级页）即隐藏，返回一级页恢复。隐藏时不得残留底部安全区空白。
3. **分屏 + 非通栏规则**：TabBar 仅位于左列底部且宽度严格等于左列宽度；仅当该 Tab 处于一级页（分屏左列列表，右列可展示任意页面详情，含仅右列 push 的下一级页面）时展示；页面内全屏 push 次级页（如 V04 → V05 关于、V01 → V03 报告，`fullScreenSecondary == true`）时隐藏，返回后恢复；仅右列 push 不隐藏 TabBar。左列列表底部为 TabBar 预留 56pt 滚动空间；右列详情始终延伸至底部安全区。
4. **分屏 + 通栏规则**：TabBar 宽度等于整屏宽度，所有页面（含全屏 push 次级页与仅右列 push 的下一级页面）保持可见，不因 push 隐藏。
5. 滚动不收起：iOS 26+ 若系统提供 TabBar 滚动收起/最小化行为必须显式关闭；自绘栏不随滚动改变高度或位置。
6. TabBar 背景与页面背景区隔清晰：浅色 `#FFFFFF` + 顶部分割线；深色 `#0C1433`；左列模式下右边缘补 0.5pt `separator` 边线；图标/文字选中 `brandPrimary`，未选中 `textTertiary`。

### 4.4 顶部导航栏规范

**呈现开关**：V04 提供「顶部通栏导航」开关（`LabSettings.unifiedTopNavigation`，持久化，默认开），仅影响左右分屏布局：
- **开（默认，通栏）**：分屏时左右两列共用一条横跨整屏的导航栏（系统 `UINavigationController` 导航栏），标题 = 当前选中页面名，右侧按钮 = 当前页面操作（如 S01 的「重置」）；左列列表自身不单独带导航栏。
- **关（左右页面导航分开）**：分屏时左右两列各展示一条与系统导航栏同高、顶部对齐的独立导航栏（高度动态取系统导航栏高度，如 iPadOS 27 为 54pt、iPhone Duo 展开横屏/竖屏为 58pt；与系统栏同色、同字体、同阴影、风险区避让一致；顶部内边距取系统导航栏实测距屏幕顶端偏移：iPad 32pt、Duo 24pt。Duo 展开竖屏下窗口/控制器 SafeArea 顶部为 82pt（= 24pt 顶部偏移 + 58pt 系统导航栏高度），需用「SafeArea 顶部 − 系统导航栏高度」还原 24pt；Duo 展开横屏（悬浮状态栏，SafeArea 顶部为 0）沿用系统导航栏可见时实测/缓存的 24pt 偏移，确保独立导航栏与通栏系统导航栏的 frame 一致）：
  - 左列导航栏标题 = Tab 名称（如「设备」），无返回按钮；
  - 右列导航栏标题 = 当前选中页面名，右侧按钮 = 当前页面操作；
  - 两条导航栏宽度各等于所在列宽度（各占窗口 50%），此时外部通栏导航栏隐藏；左右列内容分别避让各自导航栏。

**次级页呈现开关**：V04 提供「次级页全屏切换」开关（`LabSettings.fullScreenSecondary`，持久化，默认开），仅影响左右分屏布局下的下一级页面（单栏布局不受影响）：
- **开（默认，全屏切换）**：在右侧页面内点击入口进入下一级页面时，仍 push 到 Tab 外层 `UINavigationController`，全屏覆盖左右两列（现有行为）；返回后恢复原分屏状态与顶部导航模式。
- **关（仅右列 push）**：右侧列拥有独立导航栈 `JGSRightColumnNavigationController`，只在右列内 push 下一级页面（页面范围与右列等宽高，仍显示左列列表）；返回只 pop 右列栈。右列自身的 `UINavigationBar` 始终隐藏，下一级页的标题、右侧操作按钮与返回按钮按下方第 6 条镜像到顶部通栏导航栏或右列独立导航栏。把开关从关切回开（全屏模式）时，若右列已有 push 页面则右列弹回 Root。

1. 每个 Tab 外层只有一个 `UINavigationController`（仅右列 push 模式下右列另有一个独立 `JGSRightColumnNavigationController`，其自身导航栏始终隐藏，不构成第二条可见导航栏）；导航栏使用 inline 标题（不使用 large title），不随滚动隐藏或缩小。
2. 禁止 `hidesBarsOnSwipe`、`hidesBarsOnTap`、`hidesBarsWhenVerticallyCompact`。
3. 单栏（含紧凑宽度、折叠态、iPhone Duo 展开态竖屏且 `duoPortraitSplit == false`）：始终使用单条标准导航栏，不受顶部通栏与次级页全屏切换开关影响。根页标题 = Tab 名称（如「设备」）；详情页标题 = 页面名，返回按钮文案 = 上一级标题。
4. 分屏 + 顶部通栏（默认）：仅存在一条通栏导航栏，不出现第二条导航栏；切换左列选中行时通栏标题与右侧按钮原地更新。
5. 分屏 + 左右分开：仅左右两条列内导航栏可见，外部通栏导航栏隐藏；列内标题与右侧按钮随选中行原地更新。
6. **下一级页面呈现分两种模式**（仅分屏布局；单栏布局始终 push 到当前导航栈全屏展示，不受 `fullScreenSecondary` 开关影响）：
   - **6.1 全屏切换**（`fullScreenSecondary == true`，默认）：二级页（用例子页、报告详情、设置、关于）为全屏 push 页，push 到 Tab 外层 `UINavigationController`，覆盖左右两列：无论顶部通栏/分开开关为何，push 后均展示通栏导航栏与返回按钮；返回后恢复原分屏状态与顶部导航模式（分开模式恢复左右两条独立导航栏）。
   - **6.2 仅右列 push**（`fullScreenSecondary == false`）：下一级页面 push 到右列独立导航栈 `JGSRightColumnNavigationController`，页面范围与右列等宽高（仍显示左列列表，左列列表始终可交互）；外层 Tab 导航栈不变（仍停留在根容器）。右列自身导航栏始终隐藏，下一级页的标题、右侧操作按钮与返回按钮镜像到：
     - **顶部通栏模式**（`unifiedTopNavigation == true`）：唯一的外层通栏导航栏；左按钮 = 返回（点击仅 pop 右列栈），标题 = 当前右列页名，右侧按钮 = 当前右列页面操作；
     - **左右分开模式**（`unifiedTopNavigation == false`）：右列独立导航栏（左返回 + 标题 + 右按钮）；左列导航栏仍显示 Tab 名称、无返回按钮。
   - 仅右列 push 时返回按钮 accessibilityIdentifier 为 `nav.right.back.<tab>`（如 `nav.right.back.lab`）；点击仅 pop 右列栈回到右列 Root（当前选中页详情），返回按钮消失、标题与右侧按钮恢复为当前选中页。
   - 仅右列 push 不改变该 Tab 在左列的一级页状态，TabBar 可见性按 §4.3「仅右列 push」规则处理（通栏保持可见；仅左列模式下仍只在左列底部可见）。
   - 仅右列 push 后，点击左列任意行（包括当前已选中行）都会把右列导航切换到所选页面重新生成的 Root（清空已 push 的二级页），返回按钮消失。
   - 把开关从关切回开（全屏模式）时，若右列已有 push 页面则右列弹回 Root。
7. 导航栏背景：浅色 `#FFFFFF`，深色 `#071026`；标题 `textPrimary`；返回/操作按钮 `brandPrimary`。
8. **iPhone Duo 外屏/展开横屏贴顶**：当 `safeAreaInsets.top == 0` 且状态栏悬浮时，导航栏背景需向上补齐至屏幕顶端（参考 Demo 做法：测量导航栏顶部与 `safeAreaInsets.top` 的差值并用导航栏同色背景补画），不得出现顶部空隙；左右分开模式的两条列内导航栏同样按各自状态栏高度向上补齐背景。
9. 导航栏与内容之间不使用大阴影；需要分隔时用 0.5pt `separator`。

### 4.5 分屏（左右等分）规范

1. **等分**：左列与右列宽度严格相等，各占容器可用宽度 50%（误差 ≤ 1pt）；分割线 0.5pt 位于正中，颜色 `separator`；在 iPhone Duo 上分割线与铰链中线对齐。
2. **左列 = 功能菜单**：分组列表（每 Tab 内按 2~3 个分组展示页面），行高 ≥ 56pt，包含图标、页面名、副标题（一句话说明）、右侧最近状态点（若该页有用例）。选中行：`brandPrimary` 8% 背景 + 左侧 3pt 高亮条 + 图标/标题变主色；未选中无背景。
3. **右列 = 详情**：默认选中并展示该 Tab 第一个页面（不允许空态）；切换左列行时右列原地更新，不推入导航栈、不闪白。开启「次级页全屏切换」（`fullScreenSecondary == true`）时右列详情始终原地更新；关闭该开关（仅右列 push）后右列拥有独立导航栈 `JGSRightColumnNavigationController`，在右列内 push 下一级页面后，点击左列任意行（包括当前已选中行）都会把右列导航重置为所选页面重新生成的 Root（清空已 push 的二级页），左列列表始终可交互。
4. **独立滚动**：左右两列各自垂直滚动，互不影响；右列内容按右列宽度布局，禁止按整屏宽度绘制后裁切（除非严格依赖 `safeAreaLayoutGuide.left`，否则一律直接约束到右列容器）。
5. **安全区**：两列内容分别按各自安全区避让（顶部避让通栏导航栏，底部避让 TabBar，横屏避让刘海/圆角/铰链）；可点击控件不得落在铰链或圆角不可用区域。
6. **状态保持（仅当前会话）**：切换页面、旋转、展开/折叠、窗口缩放、Tab 切换时，保留当前 Tab、当前选中页面（`LabSettings.lastSelectedPageID(forTabID:)` 仅内存）、页面内输入内容与滚动位置（用 `PageStateStore` 缓存，至少覆盖当前 Tab 的已访问页面）。**应用进程重启后不恢复上次选中的 Tab（`selectedTabIndex` 仅内存，默认第 1 个 Tab 即设备 Tab）、各 Tab 菜单选中页（设备 Tab 默认 D01，不写 `jgs.lab.state.lastPage.*`）、外观分段、日志分段/选项按钮**，全部回到默认初始态；仅开关类设置（UISwitch）从 `UserDefaults` 恢复。
7. **实现路线**：不采用 `UISplitViewController`（其列导航、折叠行为与「通栏单导航栏 + 恒定底部 TabBar + 精确 50/50」冲突）；采用自定义容器控制器 + 外层单一 `UINavigationController` 承载通栏/全屏导航栏；仅右列 push 模式下右列另使用独立 `JGSRightColumnNavigationController`（自身导航栏隐藏，导航项镜像到外层通栏栏或右列独立导航栏）。
8. 分屏与单栏切换时不做整页重建动画，直接更新约束与子控制器布局；旋转/姿态变化使用系统转场动画即可。
9. **持久化边界（仅开关设置）**：落盘到 `UserDefaults` 的仅限 UISwitch 类开关——`LabSettings` 的 `autoObservePosture`、`includeManualHint`、`unifiedTopNavigation`、`fullWidthTabBar`、`duoPortraitSplit`、`fullScreenSecondary`（`jgs.lab.settings.*`）；`LabLogConfig` 的 `isEnabled`（日志总开关）、`useNSLog`（`jgs.lab.log.*`）；D03 姿态监听开关（`jgs.lab.device.d03.observe`）。不再落盘、仅当前进程内存的点击状态：`LabSettings.selectedTabIndex`（重启默认选中第 1 个 Tab，即设备 Tab）、`LabSettings.lastSelectedPageID(forTabID:)`（同会话内切换 Tab 再返回仍保留该 Tab 上次选中页；重启后各 Tab 回到默认页，设备 Tab 默认 D01，不写入 `jgs.lab.state.lastPage.*`）、`LabSettings.appearance`（外观分段点击立即生效但仅会话内，重启恢复默认「跟随系统」）、`LabLogConfig.mode`（默认 `.func`）、`level`（默认 `.debug`）、`lengthLimit`（默认 `0`）、`truncating`（默认 `.middle`）（点击/输入仅会话内生效并同步 V04/B05 与 `JGSLogger`，重启恢复默认）。报告历史/索引（`ReportStore`）、演示 UserDefaults/Keychain 数据与 B01/B02 演示键索引、Documents 导出报告不属于点击状态，保持原持久化。启动时清理历史遗留的旧键（`jgs.lab.settings.appearance`、`jgs.lab.settings.selectedTabIndex`、`jgs.lab.state.lastPage.*`、`jgs.lab.log.mode`、`jgs.lab.log.level`、`jgs.lab.log.lengthLimit`、`jgs.lab.log.truncating`），避免旧版本残留恢复；开关类键保留。

### 4.6 单栏规范

1. 根页为功能菜单列表（与分屏左列同一份数据源和 cell）；点击进入详情页 push，导航栏显示返回。
2. 详情页底部隐藏 TabBar（按 §4.3 规则），返回根页后恢复。
3. 列表采用 inset grouped 样式或自绘卡片分组，分组标题 13 Medium `textSecondary`，分组间距 24。
4. 从详情页返回时，列表保留滚动位置与选中高亮。

### 4.7 形态切换状态机

| 当前状态 | 切换事件 | 目标状态与处理 |
| --- | --- | --- |
| 单栏·列表 | 进入分屏条件 | 切换为分屏，左列列表保留滚动位置，右列展示「上次选中页」（无则第一页） |
| 单栏·详情页 | 进入分屏条件 | 出栈回到容器，切换为分屏，右列展示该详情页，左列高亮对应行 |
| 分屏 | 退回单栏条件 | 切换为单栏列表，保留上次选中页高亮但不自动 push |
| 分屏·二级页（全屏 push） | 形态变化 | 保持二级页不变，底部容器布局按其最新形态更新，返回后正确呈现 |
| 分屏·右列二级页（仅右列 push） | 点击左列任意行（含当前已选中行） | 右列导航重置为所选页面重新生成的 Root（清空已 push 的二级页），返回按钮消失；左列高亮所选行，左列列表保持可交互 |
| 分屏（Duo 展开竖屏，`duoPortraitSplit == true`） | 关闭「iPhone Duo 竖屏左右分屏」（`duoPortraitSplit` → `false`） | 切换为单栏列表（左列列表全宽、右列详情消失），保留上次选中页高亮但不自动 push；TabBar 转为单栏规则（一级页整屏宽度显示、次级页隐藏） |
| 单栏（Duo 展开竖屏，`duoPortraitSplit == false`） | 打开「iPhone Duo 竖屏左右分屏」（`duoPortraitSplit` → `true`） | 切换为左右 50/50 分屏，左列列表保留滚动位置，右列展示上次选中页（无则第一页） |
| 分屏（任意开关组合） | 旋转为 iPhone Duo 展开横屏 | 始终保持左右 50/50 分屏（`duoPortraitSplit` 不影响横屏） |
| 分屏·右列二级页（仅右列 push） | 切换「次级页全屏切换」关 → 开 | 右列弹回 Root（清空右列已 push 的二级页），恢复全屏 push 规则 |
| 任意 | Tab 切换再返回 | 恢复该 Tab 上次的选中页、导航栈（外层导航栈为根容器或一个全屏二级页；仅右列 push 模式下另保留右列导航栈）与页面状态（仅当前会话） |
| 任意 | 深色/浅色切换 | 更新全部颜色与图片渲染模式，不重建页面（会话内切换）

> 上表「状态保持」与最后两行仅限当前会话（同一应用进程内）：Tab 切换再返回、形态变化后可恢复上次选中页；应用进程重启后不恢复上次选中的 Tab、菜单页、分段/选项按钮，全部回到默认初始态；仅开关类设置从 `UserDefaults` 恢复（如 V04 外观分段回到「跟随系统」、日志模式回到 `func`、级别回到 `debug`、截断方式回到 `middle`、长度限制回到 0、B05 与 V04 共用同一 `LabLogConfig` 并同步回到默认）。

**监听来源**：`viewWillTransition(to:with:)`、`traitCollectionDidChange`、`JGSDevicePostureDidChangeNotification`、`UIWindowScene` 几何变化回调，以及 `LabSettings.didChangeNotification`（`duoPortraitSplit`、`fullScreenSecondary` 等设置变化）；统一走 `setNeedsLayoutForAdaptation()` 合并处理，避免重复刷新。

### 4.8 适配验收硬指标（UI 自动化断言）

- 分屏时 `leftColumn.frame.width == rightColumn.frame.width`（±1pt），两列 y/height 相同。
- 分屏 + 顶部通栏（默认）：`navigationBars.count == 1` 且 `navBar.frame.width == 窗口宽度`，标题同步当前选中页。
- 分屏 + 顶部左右分开：存在左右两条导航栏，宽度各为窗口 50%（±1pt）、顶部对齐；左标题 = Tab 名称，右标题 = 当前页名；外部通栏导航栏不可见。
- 单栏：一级页底部通栏 TabBar 可见（宽度 = 窗口宽度）；进入详情页（次级页）后 TabBar 不可见，返回后恢复。
- 分屏 + 底部通栏（默认）：TabBar 底部对齐窗口底部、宽度 = 窗口宽度，任意页面（含全屏次级页、仅右列 push 的下一级页面）保持可见。
- 分屏 + 底部仅左列：TabBar 宽度 = 左列宽度（窗口 50%），仅一级页可见；全屏 push 次级页后不可见，返回后恢复；仅右列 push 不隐藏 TabBar（仍仅在左列底部可见，宽度 = 左列宽度）；右列详情不预留 TabBar 高度。
- iPhone Duo 展开竖屏 + `duoPortraitSplit == false`：切换为单栏——左列列表全宽（`list.frame.width == 窗口宽度`）、右列详情消失、TabBar 全宽且仅一级页可见；旋转为横屏后仍保持 50/50 分屏（不受该开关影响）。
- iPhone Duo 展开竖屏 + `duoPortraitSplit == true`（默认）：左右 50/50 分屏；关闭开关再打开恢复分屏，选中页保持。
- 仅右列 push（`fullScreenSecondary == false`）：右列内 push 下一级页面后，`detail.<page>` 宽度 ≈ 窗口 50%（±1pt）、`minX` ≈ 窗口中线（±1pt）、高度 == 窗口高度；左列列表仍可见且可交互；外层 Tab 导航栈不变（`viewControllers.count == 1` 且仍为根容器）。
- 仅右列 push 后返回按钮 `nav.right.back.<tab>` 存在（顶部通栏模式位于唯一外层通栏导航栏；左右分开模式位于右列独立导航栏，左列导航栏标题仍为 Tab 名称），右列自身导航栏不可见；点击后仅 pop 右列栈并返回右列 Root，返回按钮消失，标题/右侧按钮恢复为当前选中页。
- 仅右列 push 后点击左列任意行（包括当前已选中行）：右列二级页消失并显示所选页重新生成的 Root，返回按钮消失；左列列表始终可交互。
- 切换 `fullScreenSecondary` 关 → 开且右列已有 push 页面：右列弹回 Root，返回按钮消失。
- iPad 上不存在侧边栏（无宽度 > 0 的 sidebar 容器、无顶部标签栏）。
- TabBar 在滚动时不高收起/最小化；导航栏不随滚动隐藏或缩小。
- 外屏导航栏顶部 y == 0（贴顶，无空隙）。
- 构建产物 `Info.plist`：`CFBundleShortVersionString` 取 `Config/AppVersion.xcconfig` 的 `MARKETING_VERSION`（来自 `JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig` 的 `MARKETING_VERSION`，当前 `1.4.7`），由编译后脚本 `JGSScripts/JGSBaseLabUpdateInfoPlistVersion.sh` 同步到本次构建产物；`CFBundleVersion` 由编译后脚本 `Modify Build After Compile`（调用 `JGSScripts/JGSModifyAfterCompile.sh` 同步逻辑）设置为构建产物二进制文件最后修改时间，格式 `yyyyMMdd.HHmm`（如 `20261226.0027`），**本次构建即生效**。
- 仅开关类设置重启保持：四项导航/TabBar 开关（`unifiedTopNavigation`、`fullWidthTabBar`、`duoPortraitSplit`、`fullScreenSecondary`）、运行偏好（`autoObservePosture`、`includeManualHint`）、日志总开关（`isEnabled`）、`useNSLog`、D03 姿态监听开关（`jgs.lab.device.d03.observe`）写入 `UserDefaults`，应用重启后保持。
- 非开关点击状态重启不恢复、回到默认初始态：`selectedTabIndex`（重启后 TabBar 仅第 1 个 Tab 即设备 Tab 选中）、各 Tab 最近选中页（设备 Tab 默认选中 D01 并展示 D01；安全 Tab 回到 S01）、V04 外观分段（默认「跟随系统」）、日志模式（默认 `func`）、级别（默认 `debug`）、长度限制（默认 0）、截断方式（默认 `middle`）；B05 与 V04 共用 `LabLogConfig` 并同步回到默认；启动时清理历史遗留旧键（`jgs.lab.settings.appearance`、`jgs.lab.settings.selectedTabIndex`、`jgs.lab.state.lastPage.*`、`jgs.lab.log.mode`、`jgs.lab.log.level`、`jgs.lab.log.lengthLimit`、`jgs.lab.log.truncating`），不恢复旧版本残留的点击状态。

---

## 5. 功能需求详述

> 每页统一遵循 4.1 的「顶部说明 → 演示区 → 关联验证区」结构。以下只描述各页差异化内容与验收要点。所有结果展示均实时更新，操作失败必须有明确错误文案（`JGSToast` 或内联提示），禁止静默失败或崩溃。

### 5.1 设备 Tab

#### D01 设备概览

- **定位**：展示当前运行环境的完整画像，作为「设备信息」总入口。
- **内容**：分组卡片展示：
  - 应用信息：`bundleId`、`appVersion`、`buildNumber`、`sysUserAgent`、`appUserAgent`。
  - 设备信息：`deviceName`、`deviceMachine`、`deviceMachineIdentifier`、`deviceModel`、`systemName`、`systemVersion`、`localizedModel`、`isSimulator`、`isFullScreen`、`isFoldableDevice`、`postureString`。
  - 屏幕与安全区：`JGSWindowSize()`、`JGSDisplayScale()`、`JGSInterfaceOrientation()`、`JGSDevice.safeAreaInsets`、`JGSKeyWindow()` 尺寸。
  - 运行时环境：IP 地址（`ipAddress:` 返回内容，空则显示「未获取」）。
- 提供「刷新」按钮（重新拉取全部字段）与「复制全部」（写入系统剪贴板，成功后 Toast 提示）。
- 页面顶部的 hero 卡片展示设备型号 + 系统版本 + 形态徽标（折叠/展开/普通/模拟器）。
- **API**：`JGSDevice`、`JGSDevice.appInfo`、`JGSKeyWindow()`、`JGSWindowSize()`、`JGSDisplayScale()`、`JGSInterfaceOrientation()`、`JGSDevice.safeAreaInsets`。
- **验收**：所有字段有值（无值显示 `—`，不显示 `(null)`/`nil`）；旋转/折叠后 500ms 内刷新为最新值；与 Xcode 设备信息一致。

#### D02 机型识别

- **定位**：验证设备标识链路（机器标识 → 本地加密设备清单 → 市场名称）。
- **内容**：
  - 三行对照：`deviceMachineIdentifier`（如 `iPhone19,4`）、`deviceMachine`、`deviceModel`（市场名）。
  - 「设备清单」信息：清单来源说明（`JGSourceBase.bundle` 内置 `JGSiOSDeviceList.json.sec`）、是否命中、当前系统是否在清单中。
  - 模拟器模式提示：当 `isSimulator == true` 时展示「取 `SIMULATOR_MODEL_IDENTIFIER` 映射」说明。
  - 「标识说明」折叠说明：模拟器与真机取值来源差异。
- **API**：`JGSDevice.deviceMachineIdentifier`、`deviceMachine`、`deviceModel`、`isSimulator`。
- **验收**：当前设备型号识别为有效市场名（非空、非 `Unknown`、非 `iPhone`）；模拟器能正确映射。

#### D03 姿态与折叠

- **定位**：折叠设备（iPhone Duo）姿态能力与监听演示；非折叠设备明确展示降级结果。
- **内容**：
  - 状态卡：`isFoldableDevice`、`isHingeAvailable`、`currentPosture`（枚举值 + 中文名）、`postureString`、`currentHingeStatus`、`currentHingeAngle`（同时显示弧度和角度值，保留 2 位小数）。
  - 监听开关：开启/关闭 `startObservingPostureChanges` / `stopObservingPostureChanges`，属 UISwitch 类开关设置，状态持久化（`jgs.lab.device.d03.observe`），默认开启，应用重启后保持。
  - 「姿态变化时间线」列表：每条记录时间（HH:mm:ss.SSS）、触发来源（折叠/展开/旋转/尺寸变化）、姿态、铰链状态、角度；最多保留 50 条，可清空。
  - 非折叠设备提示文案：「当前设备不支持折叠姿态，姿态恒为 Unknown，以下监听逻辑自动降级」。
- **交互**：展开/折叠、旋转设备时，时间线实时追加，状态卡 500ms 内更新；姿态未变化时不追加记录。
- **API**：`JGSDevice.isFoldableDevice`、`isHingeAvailable`、`currentPosture`、`currentHingeStatus`、`currentHingeAngle`、`postureString`、`startObservingPostureChanges`、`stopObservingPostureChanges`、`JGSDevicePostureDidChangeNotification`（`userInfo["posture"/"hingeStatus"/"hingeAngle"]`）。
- **验收**：通知的 `userInfo` 字段与 API 实时取值一致；停止监听后不再追加记录；重复点击开启不会产生重复记录；页面退出时不在后台残留重复监听（由全局单例统一管理，页面只订阅通知）。

#### D04 窗口与安全区

- **定位**：多窗口/折叠场景下安全取值接口的可视化。
- **内容**：
  - 几何对比图：一个按真实比例绘制的屏幕矩形，内层绘制安全区矩形、导航栏/TabBar 占用区、铰链中线（Duo 展开态），并标注各边数值。
  - 数值列表：窗口尺寸、`JGSDisplayScale()`、方向（含是否竖屏/横屏）、`safeAreaInsets` 四边、`isFullScreen`、`JGSKeyWindow()` 的 bounds。
  - 说明卡：为何禁止 `UIScreen.mainScreen` / `keyWindow` / `statusBarOrientation`。
- **交互**：旋转、分屏、折叠、窗口缩放时几何图与数值实时变化。
- **API**：`JGSKeyWindow()`、`JGSWindowSize()`、`JGSDisplayScale()`、`JGSInterfaceOrientation()`、`JGSInterfaceOrientationIsPortrait()`、`JGSInterfaceOrientationIsLandscape()`、`JGSDevice.safeAreaInsets`、`JGSDevice.isFullScreen`。
- **验收**：数值与当前页面实际安全区一致；`safeAreaInsets` 非负且不超过窗口尺寸；`JGSInterfaceOrientationIsPortrait` 与 `IsLandscape` 互斥且至少一个为真。

#### D05 环境检测

- **定位**：环境与安装包自检信息展示（只读，不阻断使用）。
- **内容**：
  - 运行环境：`isSimulator`、系统版本、`systemVersionBelow:` 示例（与 15.0 / 当前系统比较）。
  - 越狱检测：`isDeviceJailbroken` 结果徽标（正常 / 检测到异常），并注明「仅展示检测结果，不影响任何功能」。
  - 重签名检测：提供输入框（可留空，多个 Team ID 用英文逗号分隔），调用 `isAPPResigned:` 展示结果与当前签名 Team ID（从 `appInfo` 或 Bundle 读取一次展示）。
  - IP 地址：`ipAddress:YES` / `ipAddress:NO` 两个结果；没有则显示「未获取」。
- **验收**：模拟器下不误报越狱；输入非法/空字符串不崩溃；结果只读展示，无任何拦截行为。

#### D06 网络与可达性

- **定位**：Reachability 状态与多监听者演示。
- **内容**：
  - 当前状态卡：`reachabilityStatus`、`reachable`、`reachableViaWiFi`、`reachableViaWWAN`、`WWANType`、`reachabilityStatusString`（中英文随本地化）。
  - 「多监听者」实验：注册观察者 A / B 两个卡片，各自显示最近 5 次回调（时间 + 状态）；支持移除 A、移除 B、全部重新注册；提示「切换飞行模式或 Wi-Fi 观察回调」。
  - 事件日志：最近 10 条状态变化。
- **API**：`JGSReachability.sharedInstance`、`startMonitor`、`addObserver:statusChangeBlock:`、`removeStatusChangeBlockWithObserver:`、`addObserver:selector:`、`removeSelectorWithObserver:`。
- **验收**：状态文案非空；两个观察者互不影响；移除一个后另一个仍能收到回调；页面销毁时移除自身观察者，无泄漏。

### 5.2 界面 Tab

#### U01 HUD 实验室

- **Loading 区**：
  - 类型选择（库支持的 HUD 类型：SpinningCircle、Indicator、CustomView 等，横向胶囊选择）。
  - 消息输入框（可留空），「指定容器」开关（开启后在页面内嵌演示容器中展示，否则在窗口展示）。
  - 按钮：显示并 2 秒后自动隐藏、显示并保持 3 秒（提示手动「隐藏」）、隐藏当前、隐藏全部。
  - 实时状态：当前是否在显示、展示次数。
- **Toast 区**：
  - 文案输入框（默认示例文案）、样式选择（信息/成功/失败）、展示位置（居中/底部，若库 API 仅提供默认位置则仅展示默认并说明）、时长选择（1s / 2s / 3s）。
  - 按钮：显示 Toast；连续点击 3 次验证排队/覆盖行为。
- **验收**：显示/隐藏后页面无残留遮罩，不阻碍后续点击；在指定容器显示时只影响容器区域；所有 Loading 类型切换不崩溃；自动隐藏时间误差 ≤ 0.5s。

#### U02 弹窗实验室

- **内容**：展示库对 `UIAlertController` 的封装能力：普通提示、带取消/确认的确认框、带文本输入框的弹窗、ActionSheet（iPad 上需正确呈现 popover，不崩溃）。
- **交互**：每个操作按钮点击后回调结果写入页面底部「回调记录」列表（时间 + 按钮文案）。
- **验收**：每个弹窗可正常弹出/关闭；回调记录与点击一致；iPad 分屏/旋转时弹窗锚点正确，无约束告警崩溃。

#### U03 字符串与 URL

- **字符串区**：输入框 + 操作按钮矩阵：截取（按范围/前后缀）、包含判断、前缀/后缀校验、替换、去空白；点击后结果区展示返回值与类型。预设 3 组示例可一键填充。
- **URL 区**：输入 URL 字符串，展示 scheme/host/path/query 解析结果、query 参数键值列表、URL 编码/解码结果、拼接参数后的 URL。
- **验收**：空串、中文、emoji、超长字符串、非法 URL 均不崩溃并给出明确提示；正确用例结果与预期一致。

#### U04 颜色与图片

- **颜色区**：输入 Hex（如 `#2563EB`、`#2563EB80`）与 Alpha 滑块，展示色块、RGB/HSB 分量、十六进制字符串；预设品牌色板（`#2563EB`、`#38BDF8`、`#7C3AED`、`#0A1238`、`#16A34A`）。
- **图片区**：使用内置示例图（品牌渐变图/Logo）展示 `UIImage` 扩展能力：尺寸读取、缩放、圆角/圆形裁剪、JPEG/PNG 编码大小对比；展示前后缩略图与字节数。
- **验收**：非法 Hex 有提示不崩溃；生成图片非空且尺寸符合输入；透明通道正确处理。

### 5.3 安全 Tab

> 所有演示仅在本地内存/沙盒临时文件进行，不联网，不上传，不在日志中明文打印密钥。

#### S01 AES 加解密

- **输入**：算法选择（AES-128 / AES-256）、明文输入（默认示例文案）、密钥输入（显示长度校验提示，如 16/32 字符）、IV 输入（可留空，说明空 IV 行为）、操作对象（字符串 / Data / 文件）。
- **操作**：加密、解密；文件模式：在沙盒生成临时文本文件 → 加密 → 解密 → 校验往返一致，展示各步结果与文件字节数。
- **输出**：密文（Base64 或 Hex，等宽字体、可复制）、解密结果、是否往返一致徽标、耗时（ms）。
- **验收**：加解密往返一致；错误密钥或篡改密文解密不返回原明文（应为空或失败提示）；空输入给出校验提示；AES-128 与 AES-256 均正确；文件模式结束后清理临时文件。

#### S02 RSA 加解密与签名

- **内容**：内置一组演示用 RSA 公钥/私钥（随包资源，明确标注「演示密钥，禁止用于生产」）。
- **加解密区**：明文输入 → 公钥加密 → 密文展示 → 私钥解密 → 解密结果展示与一致性徽标；限制输入长度并在超长时给出说明（RSA 明文长度限制）。
- **签名区**：待签名文本、摘要算法选择（库支持的 `JGSRSASignatureDigest` 枚举）、签名算法（`SecKeyAlgorithm` 支持的签名算法）；生成签名（Base64/Hex）→ 验签；提供「篡改一位后验签」按钮。
- **验收**：加解密往返一致；验签通过；篡改后验签失败；非法密钥/空输入有提示不崩溃。

#### S03 Hash 与 Base64

- **Hash 区**：输入文本或选择一个内置文件，计算 SHA-256；文本模式同时展示预期参考向量（内置 N 组已知明文/摘要向量）对比结果；从沙盒文件读取时展示文件路径与摘要。
- **Base64 区**：输入字符串，展示 Base64 编码结果与解码还原结果；支持切换「标准/无换行」展示；展示 Data ↔ Base64 String 两种 API 结果。
- **验收**：SHA-256 与标准向量一致；Base64 往返一致；中文/emoji 编码正确；空输入有提示。

#### S04 安全键盘

- **内容**：一个演示输入区 + 键盘配置面板：
  - 键盘类型：字母键盘 / 符号键盘 / 数字键盘 / 身份证键盘（如库提供，实际以头文件初始化方法为准）。
  - 内容展示：密文/明文展示开关（系统 `secureTextEntry`，默认密文展示）；密文展示时以掩码显示并可使用逐字符加密开关，明文展示时逐字符加密开关不生效，输入框按系统键盘明文效果展示。
  - 配置开关：逐字符加密（`aesEncryptInputCharByChar`，仅密文展示时生效）、数字随机（`randomNumPad`）、全角符号（`enableFullAngle`）、随机键盘（`randomPad`）、点击高亮（`enableHighlightedWhenTap`）。
  - 演示输入框：使用安全键盘输入，支持密文/明文展示即时切换且保留已输入内容，实时展示密文/明文长度与字符数（不显示密钥）；提供「清空」。
  - 交互说明卡：不支持复制、粘贴、选择、长按菜单；使用安全键盘时隐藏系统键盘（按库要求处理）。
- **验收**：切换配置后重建键盘立即生效；大小写切换、符号与数字切换、全半角切换、数字随机排列可用；长按输入框不出现系统菜单；输入内容不以明文出现在系统键盘缓存/剪贴板；退出页面键盘正确释放无内存泄漏。

#### S05 完整性校验

- **定位**：展示 `JGSIntegrityCheckResourcesHash` 对当前安装包的资源校验结果。
- **内容**：
  - 顶部结果卡：校验状态（通过 / 发现异常 / 校验中）、耗时、校验项数量。
  - 明细列表：异常文件列表（`unpassFiles`）与 `Info.plist` 异常项（`unpassPlistInfo`），无异常时展示「全部资源与初始打包记录一致」。
  - 配置说明折叠卡：五类黑白名单（`checkInfoPlistKeyBlacklist`、`checkFileSubDirectoryWhitelist`、`checkFileNameBlacklist`、`checkFileDirectoryBlacklist`、`checkFileExtesionBlacklist`）的含义与当前生效值（只读展示）。
  - 「重新校验」按钮；说明文字：校验记录在打包阶段由脚本写入，本页仅做运行期比对。
- **API**：`JGSIntegrityCheckResourcesHash.shareInstance`、`checkAPPResourcesHash:completion:`。
- **验收**：未篡改的安装包校验通过（`unpassFiles`、`unpassPlistInfo` 均为空）；校验异步执行不阻塞 UI；失败时页面可重试且不崩溃；构建阶段脚本按 JGSIntegrityCheck 文档接入后，App Store 打包产物校验通过。

### 5.4 基础 Tab

#### B01 Keychain 存取

- **内容**：Key 输入框（默认 `com.meijigao.jgsbaselab.demo.token`）、Value 输入框（支持普通文本/JSON 开关）、服务/访问组说明（默认使用库默认配置）。
- **操作**：保存、读取、删除、列出当前演示 Key（按应用命名空间维护的已知 Key 列表）。
- **反馈**：结果区展示返回值、类型、操作耗时；每一步操作后 Toast 轻提示。
- **验收**：保存后读取一致；重复保存新值覆盖旧值；删除后读取为空；不存在的 Key 读取返回空且不崩溃；卸载重装前 Keychain 数据保留（符合系统行为）。

#### B02 UserDefaults

- **内容**：Key/Value 输入 + 类型选择（String / Int / Double / Bool / Array / Dictionary / Data）、保存、读取、删除；当前 demo 域所有键值列表（可下拉刷新，支持单条删除）。
- **说明**：使用 `JGSUserDefaults`，所有演示键以 `jgs.lab.demo.` 为前缀，与设置键隔离。
- **验收**：各类型写入读取一致；删除后不存在；列表展示的键仅包含 `jgs.lab.demo.` 前缀项；重启应用后数据保留。

#### B03 JSON 转换

- **内容**：两个分区：
  - 「JSON → 模型」：选择内置示例模型（基础类型模型、嵌套模型、数组/字典模型、枚举/自定义 Transformable 模型），点击转换，展示模型各字段解析结果；同时提供「异常 JSON」示例（非 `{`/`[` 开头、字段类型不匹配、缺字段），展示优雅失败结果（nil/默认值）不崩溃。
  - 「模型 → JSON」：将演示模型转为字典/JSON 字符串并展示。
- **API**：`JGSJSON` 的 `jg_transform(from:)`、`jg_plainValue()`、`JGSTransformable`、`JGSComparable`、`JGSMeasurable`、`JGSRawRepresentable`，以及 NS 桥接类型（`NSString`、`NSNumber`、`NSArray`、`NSDictionary` 等）。
- **验收**：内置模型全部字段符合预期；异常输入不崩溃；输出 JSON 为合法 JSON 且键顺序无关。

#### B04 集合与数据扩展

- **内容**：分组演示（每组 2~4 个可点击项，点击后展示结果）：
  - NSArray / Array：安全取值、类型转换、去重/排序/合并等库扩展示例。
  - NSDictionary / Dictionary：指定类型取值、安全取值、合并示例。
  - NSSet / Set：判空、成员判断、转换。
  - NSNumber：类型转换、格式化。
  - NSData：Hex 字符串互转、Base64、SHA-256 扩展结果、子数据截取。
  - NSDate：格式化字符串、时间戳解析、相对描述（以库实际提供的方法为准列 3~5 项）。
- **验收**：每组结果与预期一致（内置输入/预期断言）；越界、类型错误输入返回 nil 而不崩溃。

#### B05 日志与文件

- **日志区**：
  - 配置面板：日志总开关（`LabLogConfig.isEnabled`，默认关，属 UISwitch 开关，持久化，重启保持）、模式（库 `JGSLogMode` 枚举，默认 `.func`）、级别（`JGSLogLevel`，默认 `.debug`）、是否使用 NSLog（`useNSLog`，仅说明，Demo 默认关闭避免污染控制台；属 UISwitch 开关，持久化，重启保持）、单条长度限制（默认 `0`）与截断方式（`JGSLogTruncating`，默认 `.middle`）。其中模式/级别/长度限制/截断方式为点击或输入类非开关点击状态，仅当前会话生效并同步 `JGSLogger`，不落盘，应用重启后恢复默认值（V04 与 B05 共用同一 `LabLogConfig`，同步生效与恢复）。
  - 操作：写入一条指定级别日志、写入超长日志（触发截断）、清空缓冲。
  - 日志查看器：展示当前内存日志缓冲（时间、级别、文件行号、内容，等宽字体）。
- **文件区**：在沙盒 `Caches/JGSBaseLabDemo/` 下进行：写入文本、读取、追加、判断存在、文件大小、列出目录、删除；展示每一步结果与文件路径。
- **API**：`JGSLogger`（`enableLogWithMode:level:useNSLog:lengthLimit:truncating:`）、`JGSLogWithArgs` 系列、`JGSFileUtils`。
- **验收**：关闭日志后不再产生新日志；级别过滤正确；超长日志按配置被截断；文件操作结果与预期一致；退出页面/应用后临时目录可清理；日志总开关与 NSLog 开关重启后保持（持久化），模式/级别/长度限制/截断方式重启后回到默认（`func` / `debug` / 0 / `middle`），不保留上次点击/输入值。

### 5.5 实验室 Tab（验证与设置）

#### V01 验证中心

- **顶部**：环形通过率卡（最近一次完整运行结果）：通过数/总数、通过率百分比、运行时间、环境摘要（机型 + 系统 + 形态 + 库版本）。
- **操作**：「一键运行全部」主按钮（运行中显示进度「已完成 23/67」并可取消）；「查看最近报告」。
- **分组列表**（5 组：设备 15、界面 10、安全 17、基础 16、布局与适配 9）：每组显示名称、通过/失败/待确认计数、进度条；点击进入该组用例列表；组内每条用例可点击进入 V02，也可点击右侧「运行」单独执行。
- **手动用例**：标注「手动」徽标，点击进入 V02 后可看到步骤并选择「标记通过 / 标记失败 + 备注」。
- **首次进入**：无历史报告时显示空态（渐变插画 + 「尚无验证记录，点击下方按钮开始」）。
- **验收**：运行期间 UI 可滚动但按钮防重复点击；单条用例超时 10 秒自动判失败；取消后已完成的用例结果仍保留在报告草稿？不保留——取消视为本次运行未完成，不生成正式报告（或生成「已取消」状态报告，二选一，实现取「生成取消状态报告」，保证可追溯）。

#### V02 用例详情

- **结构**：用例编号 + 标题 + 类型徽标；所属模块与关联页面入口（可跳转）；「验证目的」；「前置条件」；「验证步骤」（有序列表）；「预期结果」；最近一次结果卡（状态、耗时、实际输出/差异说明）；按钮「运行此用例」（自动/UI 用例）或「标记通过 / 标记失败 / 待确认」（手动用例）+ 备注输入框（最多 200 字）。
- **验收**：自动用例结果与实际一致；手动标记后立即写入当前报告并刷新分组统计；用例编号唯一。

#### V03 报告详情与导出

- **内容**：报告头（报告 ID、生成时间、应用版本、库版本、设备型号与标识、系统版本、是否为模拟器、姿态、语言、主题）；汇总卡（总数/通过/失败/跳过/待确认、通过率、总耗时）；分组结果表（可折叠，每条：编号、标题、状态、耗时、消息摘要，点击展开「实际输出」）；失败用例置顶汇总。
- **导出**：按钮「导出 Markdown」「导出 JSON」→ 生成文件到 `Documents/Reports/`，随后弹出系统分享面板（`UIActivityViewController`，iPad 上设置 popover 锚点）。导出成功 Toast 提示并展示文件名。
- **验收**：两种格式字段完整、可被重新解析（JSON Schema 见附录 B）；中文与特殊字符导出不乱码；iPad 上分享面板不崩溃；导出文件不包含任何密钥或明文敏感输入。

#### V04 设置

- **外观**：跟随系统 / 浅色 / 深色（分段按钮点击仅当前会话生效并立即应用（`LabSettings.appearance` 仅内存），不落盘；应用重启恢复默认「跟随系统」）。
- **导航栏与 TabBar**（共 4 个开关，默认均开启，属 UISwitch 开关，切换后立即生效并持久化，重启保持）：
  - 「顶部通栏导航」开关（`LabSettings.unifiedTopNavigation`，默认开）：开 = 分屏时左右共用一条通栏导航栏；关 = 左右页面各自展示独立导航栏（§4.4）。
  - 「底部通栏 TabBar」开关（`LabSettings.fullWidthTabBar`，默认开）：开 = 分屏时 TabBar 横跨整屏底部；关 = 分屏时 TabBar 仅展示在左列底部（§4.3）。
  - 「iPhone Duo 竖屏左右分屏」开关（`LabSettings.duoPortraitSplit`，默认开，`accessibilityIdentifier = v04.switch.duoPortraitSplit`）：仅 iPhone Duo 展开态竖屏生效；开 = 竖屏默认维持 50/50 分屏；关 = 竖屏降级为单栏（列表 → 详情 push，TabBar 按单栏规则：一级页整屏宽度显示、次级页隐藏）。附说明：iPhone Duo 横屏始终左右分屏、不受该开关影响；折叠态外屏、iPhone 直板机、iPad 等其他设备不受影响。
  - 「次级页全屏切换」开关（`LabSettings.fullScreenSecondary`，默认开，`accessibilityIdentifier = v04.switch.fullScreenSecondary`）：仅分屏模式生效；开 = 在右侧页面内点击入口时仍 push 到 Tab 外层 `UINavigationController`，全屏切换到下一级页面（覆盖左右两列，现有行为；TabBar 通栏保持可见、仅左列模式隐藏）；关 = 右列拥有独立导航栈 `JGSRightColumnNavigationController`，只在右列内 push 下一级页面（页面范围与右列等宽高，仍显示左列列表）；返回按钮 `nav.right.back.<tab>` 仅返回右列 Root；仅右列 push 后点击左列任意行（含当前已选中行）会把右列导航重置为所选页 Root；把开关从关切回开时若右列已有二级页则右列弹回 Root。附说明：单栏布局不受该开关影响；仅右列 push 不改变 Tab 一级页状态（通栏保持可见，仅左列模式仍仅在左列底部可见）。
  - 切换后实时生效并持久化（UISwitch 开关，重启保持）；单栏与非分屏按 §4.3 规则仅在一级页展示 TabBar、进入次级页隐藏。
- **日志配置**：日志开关（`LabLogConfig.isEnabled`，默认关）、模式（默认 `.func`）、级别（默认 `.debug`）、长度限制（默认 `0`）、截断方式（默认 `.middle`）（与 B05 共用同一配置模型，改动同步）。其中仅日志总开关与「是否使用 NSLog」开关（`useNSLog`，默认关）为 UISwitch 开关，持久化（`jgs.lab.log.*`）、重启保持；模式/级别/长度限制/截断方式为分段/选项/输入类非开关点击状态，点击或输入仅当前会话生效并同步 `JGSLogger` 与 B05，不落盘，应用重启恢复默认。
- **运行偏好**：进入 App 时自动启动姿态监听（`autoObservePosture`，开关，默认开，持久化，重启保持）；验证时包含手动用例提示（`includeManualHint`，开关，默认开，持久化，重启保持）。
- **数据管理**：清除验证历史、清除演示数据（`jgs.lab.demo.` 前缀 UserDefaults + 演示 Keychain 项 + 临时文件）、清除页面缓存（保留设置）；每项操作需二次确认弹窗，完成后 Toast。
- **关于入口**：进入 V05。
- **验收**：开关类设置项重启后保持（四项导航/TabBar 开关 `unifiedTopNavigation`/`fullWidthTabBar`/`duoPortraitSplit`/`fullScreenSecondary`、运行偏好 `autoObservePosture`/`includeManualHint`、日志总开关 `isEnabled`/`useNSLog`）；非开关点击状态（外观分段、日志模式/级别/长度限制/截断方式，以及 Tab 与菜单选中状态 `selectedTabIndex`/`lastSelectedPageID`）不落盘、重启不恢复，回到默认初始态（设备 Tab 第 1 个 Tab、菜单默认选中 D01、外观「跟随系统」、日志模式 `func`、级别 `debug`、长度限制 0、截断方式 `middle`）；四项导航/TabBar 开关均可独立切换并即时重排导航栏、TabBar 与分屏布局；「iPhone Duo 竖屏左右分屏」在 Duo 展开竖屏关 → 单栏（左列列表全宽、右列详情消失、TabBar 全宽且仅一级页显示），开 → 恢复 50/50 分屏，横屏与其他设备始终分屏/不受影响；「次级页全屏切换」关 → 右列 push 只占右列（宽度 = 窗口 50%、minX = 窗口中线），左列列表仍可见，返回按钮 `nav.right.back.<tab>` 在通栏/右列独立导航栏中存在且仅返回右列 Root，左列点击任意行后右列二级页消失并显示所选页 Root、返回按钮消失，关→开时右列弹回 Root；应用重启后 V04 外观/日志模式/级别/截断回到默认分段且不再选中修改后的分段，TabBar 回到设备 Tab 且仅设备 Tab 选中，`v04.switch.duoPortraitSplit` 等开关类设置保持原开关值；清除数据不影响设置与已导出到 Documents 的报告文件（清除历史单独控制报告）。

#### V05 关于

- 应用图标、名称、版本号：应用 Version/Build 取自构建产物 `Info.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion`：Version 来自 `Config/AppVersion.xcconfig` 的 `MARKETING_VERSION`（随 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`，当前 `1.4.7`），Build 为构建产物二进制文件最后修改时间 `yyyyMMdd.HHmm`（如 `20261226.0027`），当前示例展示 `1.4.7 (20261226.0027)`；库版本与构建日期来自 `[JGSDevice appInfo]` / 库版本接口，当前示例展示 `JGSourceBase 1.4.7 (20261225)`。
- 其他信息：开源许可（MIT）摘要、隐私说明（不收集数据、无网络上传、无第三方 SDK）、开源仓库链接（可点击打开系统浏览器，仅此一处外部跳转）。
- 「验证报告存放位置」说明（应用沙盒 Documents/Reports，可通过文件 App 访问，需在 Info.plist 开启 `UIFileSharingEnabled` 与 `LSSupportsOpeningDocumentsInPlace`）。
- **验收**：应用版本/构建号与构建产物 `Info.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion` 一致，库版本/构建日期与实际依赖一致；链接可正常打开并返回应用。

---

## 6. 验证中心设计

### 6.1 用例模型

```swift
enum VerificationCaseType: String, Codable { case automated, uiTest, manual }

enum VerificationStatus: String, Codable { case notRun, running, passed, failed, skipped, pendingManual }

struct VerificationCase: Identifiable {
    let id: String              // 如 "DEV-01"
    let group: VerificationGroup // device / interface / security / foundation / adaptation
    let type: VerificationCaseType
    let title: String
    let purpose: String
    let steps: [String]
    let expected: String
    let pageID: String?         // 关联页面
    let timeout: TimeInterval   // 默认 10s
    let run: ((VerificationContext) async throws -> VerificationOutcome)?
}

struct VerificationOutcome {
    let status: VerificationStatus   // passed / failed / skipped
    let message: String              // 通过原因或失败差异
    let actual: String?              // 实际输出摘要（脱敏、≤ 2KB）
}

struct VerificationResult: Codable {
    let caseID: String
    let status: VerificationStatus
    let startedAt: Date
    let durationMs: Int
    let message: String
    let actual: String?
    let manualNote: String?
}
```

**规则**

1. `id` 全局唯一且与本文档附录 A 完全一致，不得改名或复用。
2. `automated`：进程内断言，必须可在任意界面状态后台执行（不依赖当前页面）；需要主线程的用例标注 `@MainActor`。
3. `uiTest`：布局/导航几何断言，在 `JGSBaseLabUITests` 中以 XCUITest 实现，测试代码直接断言几何与可见性，结果映射回同一 caseID；App 内运行全部时这些用例展示为「跳过（需 UI 自动化）」而非失败。
4. `manual`：App 内展示步骤，由用户在 V02 标记通过/失败/待确认；未标记的计入 `pendingManual`，不参与通过率分母？——**规则：通过率 = 通过数 ÷（总数 − 跳过数 − 待确认数）**；有待确认时在报告中标黄提示。
5. 超时（默认 10s）判 `failed`，消息「执行超时」；抛错判 `failed`，消息为错误描述；不捕获崩溃——崩溃属于缺陷。
6. 每个用例独立上下文：失败不影响后续用例继续执行；运行期间串行执行，保证结果可复现（耗时总计 ≤ 60s）。
7. 报告与库版本绑定：执行时记录 `JGSourceBase` 版本与构建日期（`[JGSDevice appInfo]` / 库 version 接口）。

### 6.2 用例覆盖与统计

| 分组 | 编号范围 | 总数 | automated | uiTest | manual | 主要覆盖 |
| --- | --- | --- | --- | --- | --- | --- |
| 设备 | DEV-01 ~ DEV-15 | 15 | 14 | 0 | 1 | 设备信息、机型映射、姿态、安全区、越狱/重签名、Reachability |
| 界面 | UI-01 ~ UI-10 | 10 | 8 | 0 | 2 | HUD、Alert、字符串/URL、颜色/图片 |
| 安全 | SEC-01 ~ SEC-17 | 17 | 14 | 0 | 3 | AES、RSA、Hash/Base64、安全键盘、完整性校验 |
| 基础 | BASE-01 ~ BASE-16 | 16 | 16 | 0 | 0 | Keychain、UserDefaults、JSON、集合扩展、日志/文件 |
| 布局与适配 | ADP-01 ~ ADP-09 | 9 | 0 | 9 | 0 | 50/50 分屏、通栏导航、底部 TabBar、贴顶、状态保持、深色 |
| 合计 | — | **67** | **52** | **9** | **6** | — |

### 6.3 执行引擎

- `VerificationEngine`：单例；状态机 `idle → running → finished / cancelled`；对外发布进度（`@Published`/回调闭包 + Notification）。
- 自动用例通过 `CaseRegistry` 按分组顺序执行；手动用例状态默认 `pendingManual`，不进入自动循环；UI 用例默认 `skipped`（消息「需在 UI 测试中执行」）。
- 运行结束后自动生成 `VerificationReport` 存入 `Documents/Reports/report-<yyyyMMdd-HHmmss>.json`，并更新 UserDefaults 中「最近报告 ID」与「历史列表索引」（最多保留 20 份，超出自动清理最旧）。
- 「一键运行全部」每次生成新报告；用户取消运行时也生成一份 `status = "cancelled"` 的报告并保留已完成的结果，保证可追溯。
- 单条重跑不单独生成历史报告，仅更新内存中当前结果与最近一次报告中的对应条目（「重跑并另存报告」列为 P2）。
- 失败隔离：任何用例的异常不得导致引擎终止；所有用例在后台断言时不得修改持久化设置或演示数据（除用例显式声明的临时沙盒目录）。

### 6.4 报告格式

**JSON**：见附录 B（`schemaVersion: 1`，字段名固定，UTF-8，日期为 ISO 8601 带时区）。

> 报告头与 JSON 中的 `app.version` / `app.build` 取构建产物 `Info.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion`（Version 来自 `Config/AppVersion.xcconfig` 的 `MARKETING_VERSION`，随 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`；Build 为构建产物二进制文件最后修改时间 `yyyyMMdd.HHmm`，见 §8.1）；`library.version` / `library.build` 取 JGSourceBase 版本与构建日期（当前示例 `1.4.7` / `20261225`）。

**Markdown 模板**：

```markdown
# JGSBase Lab 验证报告

- 报告 ID：<uuid>
- 生成时间：2026-12-16 21:30:00 +0800
- 应用版本：1.4.7 (20261226.0027)
- JGSourceBase：1.4.7（build 20261225）
- 设备：iPhone Duo / iPhone19,4 / iOS 27.1 / 展开横屏
- 环境：真机（非模拟器）· 深色模式

## 汇总

| 总数 | 通过 | 失败 | 跳过 | 待确认 | 通过率 | 总耗时 |
| --- | --- | --- | --- | --- | --- | --- |
| 67 | 63 | 1 | 2 | 1 | 98.4% | 3.2s |

## 失败用例

- SEC-05 AES 错误密钥解密：预期失败，实际返回非空数据

## 分组明细

### 设备（14/15）

| 用例 | 标题 | 类型 | 状态 | 耗时 | 说明 |
| --- | --- | --- | --- | --- | --- |
| DEV-01 | 设备型号识别非空 | automated | passed | 3ms | iPhone Duo |
```

---

## 7. 非功能需求

### 7.1 性能

| 指标 | 要求 |
| --- | --- |
| 冷启动到首屏可交互（真机） | ≤ 1.5s（不含系统启动） |
| Tab 切换 | ≤ 150ms，无卡顿 |
| 页面（列表→详情）切换 | ≤ 200ms |
| 一键运行 67 用例 | 自动部分总耗时 ≤ 10s（不含人工） |
| 内存 | 常规使用 ≤ 120MB；反复进入退出所有页面无持续增长（泄漏检测） |
| 包体积 | 下载安装包 ≤ 25MB（Release，含资源） |

要求：列表用 `UITableView`/`UICollectionView` 复用；图片异步解码；Hash/文件加解密在后台队列；避免在 `cellForRow` 中做同步耗时计算。

### 7.2 稳定性与错误处理

- 任何用户输入（空、超长、emoji、非法编码、非法 URL）不得崩溃；统一校验并提示。
- 所有异步操作有加载态与超时；连续点击做防抖；弹窗与 HUD 不叠加冲突。
- 退出页面时移除通知观察者、取消未完成异步任务。
- 无强制解包（除非有编译期/结构保证并注释说明）、无 `try!`；数组越界、字典强制转换须安全处理。

### 7.3 可访问性

- 支持 Dynamic Type（正文至少到 XXL 不截断、按钮不破版）。
- 交互控件 `accessibilityLabel` 明确，状态徽标带语音描述（如「DEV-01 通过」）。
- 文字与背景对比度符合 WCAG AA（浅/深色均验证）；不仅依赖颜色表达状态（图标 + 文案 + 颜色三通道）。
- 点击区域 ≥ 44×44pt；横屏/分屏不出现控件被遮挡。

### 7.4 本地化

- 文案全部走 `zh-Hans.lproj` / `en.lproj` 的 `Localizable.strings`（或 String Catalog），代码中不硬编码中文；页内用 `L10n.xxx` 访问。
- 设备字段值、枚举中文名、报告消息模板均本地化；校验和后缀等固定格式除外。
- 英文文案长度按 +30% 预留布局弹性。

### 7.5 隐私与安全

- 不收集、不上传任何数据；无网络请求（仅 `URLSession` 不被使用；系统分享面板属于用户主动行为）。
- 不上报崩溃日志、不做统计埋点、不接入广告/推送 SDK。
- 演示密钥、加密结果、输入内容仅在本地内存/沙盒；不写入系统日志；不读取剪贴板（仅「复制」写入）。
- Keychain 演示项命名空间 `com.meijigao.jgsbaselab.demo.*`；清除演示数据必须同时清理 Keychain 演示项，避免残留。
- 不调用 IDFA（`ASIdentifierManager`），不弹 ATT。

### 7.6 兼容性矩阵

| 维度 | 覆盖 |
| --- | --- |
| 系统 | iOS 15、iOS 16、iOS 17、iOS 18、iOS 26、iOS 27（至少各选一个代表版本在模拟器/真机验证） |
| 设备 | iPhone SE 级（小屏）、iPhone 标准/Pro Max、iPad（含 mini 与 Pro）、iPhone Duo 模拟器（折叠/展开） |
| 形态 | 竖屏、横屏、分屏 50/50、单栏、iPad 多任务窄窗口、Stage Manager 调整大小 |
| 主题 | 浅色、深色、跟随系统切换 |
| 字体 | 默认、最大辅助字号（动态字体 XXL） |
| 语言 | 简体中文、英文 |

---

## 8. 技术实施建议（供 AI 编码直接落地）

### 8.1 工程与依赖

- 独立工程 `JGSBaseLab`（位于仓库根目录），支持四种引入方式切换（统一入口 `JGSScripts/JGSBaseLabUse.sh [framework|pod|spm|source]`，不传参数默认 `source`，业务代码只写 `import JGSourceBase`）：
  - `framework`：嵌入 `JGSourceBaseSDK/JGSourceBase.xcframework`（`JGSScripts/JGSBuildXCFramework.sh` 生成，`device` + `simulator` 双切片、静态合入 `MBProgressHUD`、内嵌 `JGSourceBase.bundle`，`BUILD_LIBRARY_FOR_DISTRIBUTION=YES`）
  - `pod`：CocoaPods 本地 Pod（由 `JGSBaseLabUse.sh` 在仓库根 `Podfile` 追加 `JGSBaseLab` target，`:path` 指向仓库根目录；`JGSourceBase.podspec` 仅以 `vendored_frameworks` 引用 `JGSourceBaseSDK/JGSourceBase.xcframework`，不再提供 `subspec` / 源码 Pod），在仓库根目录执行 `pod install`，产物在 `JGSBaseLab/.build/pod/`；切换其它模式时脚本自动移除根 `Podfile` 中的 `JGSBaseLab` target 并清理
  - `spm`：本地 Swift Package（仓库根 `Package.swift`，`binaryTarget` 指向 `JGSourceBaseSDK/JGSourceBase.xcframework`）
  - `source`：源码实时编译（不使用 XcodeGen `projectReferences` 子工程引入；`Dependencies/source.yml` 在 Link Binary With Libraries 中添加根 Workspace 下 `JGSourceBase` Target 的构建产物 `JGSourceBase.framework` 引用，`sourceTree = BUILT_PRODUCTS_DIR`，由 `JGSBaseLabUse.sh` 生成工程后修正；资源 `JGSourceBase.bundle` 复用 Workspace 构建产物并拷贝至应用根目录；`MBProgressHUD` 随 `JGSourceBase` Target 经 `Swift Package Manager` 引入并静态链接合入；经根 `JGSourceBase.xcworkspace` 构建时由 Xcode 自动解析并先编译 `JGSourceBase` Target，修改 `JGSourceBase/` 源码后直接重新构建即可生效，产物在 `JGSBaseLab/.build/source/`，无需执行 `pod install`）
  - 工程由 XcodeGen 生成：`Dependencies/base.yml` 为公共配置，`Dependencies/{framework,pod,spm,source}.yml` 仅声明依赖，`project.yml` 由 `JGSBaseLabUse.sh` 生成 `include` 内容（默认模式 `source`，仓库内提交的工程即 `source` 模式）；各模式使用独立资源命名 `AppIcon-${type}` / `LaunchLogo-${type}` / `LaunchScreen-${type}.storyboard`（`${type}` 为 `Framework` / `Pod` / `SPM` / `Source`，当前内容均复制自既有 `AppIcon` / `LaunchLogo`，后续按模式替换设计稿）；`JGSBaseLab/JGSBaseLab.xcodeproj` 始终添加到根 `JGSourceBase.xcworkspace` 统一管理（与根 `JGSourceBase.xcodeproj`、根 `Pods.xcodeproj` 共用同一 Workspace），各模式使用独立 `DerivedData`（`JGSBaseLab/.build/<mode>/`）
  - `JGSourceBaseSDK/JGSourceBase.xcframework` 按消费者所用 `Xcode` 构建（`buildinfo` 记录 `Xcode` 版本与 `SOURCE_HASH`「`JGSourceBase` 目录文件 `SHA-256`」，`JGSBaseLabUse.sh` 自动检测重建），`JGSourceBaseSDK/` 纳入版本管理（含 `JGSourceBase.xcframework` 与 `buildinfo`），`.build/` 不纳入版本管理
  - `XCFramework` 构建入口：根工程 `JGSourceBase.xcodeproj` 新增 Aggregate Target `BuildFramework`（共享 Scheme `BuildFramework`），Run Script 执行 `JGSScripts/JGSBuildXCFramework.sh`（`ENABLE_USER_SCRIPT_SANDBOXING=NO`），可在 Xcode 直接构建该 Scheme 或执行 `xcodebuild -project JGSourceBase.xcodeproj -scheme BuildFramework build`；原 `JGSBaseLab/Tools/*.sh` 与仓库根 `PodInstall.sh` 已统一迁移至 `JGSScripts/` 并按功能/Target 重命名（`JGSBuildXCFramework.sh`、`JGSBaseLabUse.sh`、`JGSBaseLabUpdateVersionXcconfig.sh`、`JGSBaseLabUpdateInfoPlistVersion.sh`、`JGSBaseLabIntegrityCheckAfterCompile.sh`、`JGSPodInstall.sh`）
  - `JGS_DEPENDENCY_MODE` 构建设置写入 `Info.plist` 的 `JGS_DependencyMode`，用于 `Bundle ID` 后缀与关于页（V05）「引入方式」只读展示
  - `pod` 模式根 `Podfile` 片段（由 `JGSScripts/JGSBaseLabUse.sh pod` 追加到仓库根 `Podfile` 末尾，切换其它模式时自动移除）：

```ruby
# >>> JGSBaseLab pod mode (managed by JGSScripts/JGSBaseLabUse.sh) >>>
target "JGSBaseLab" do
  project "JGSBaseLab/JGSBaseLab.xcodeproj"
  pod 'JGSourceBase', :path => '.'
end
# <<< JGSBaseLab pod mode <<<
```

- 工程配置：
  - `PRODUCT_BUNDLE_IDENTIFIER = com.meijigao.JGSourceBaseLab-$(JGS_DEPENDENCY_MODE)`（`Framework` / `Pod` / `SPM`；应用主 Target；UI 测试 Target `JGSBaseLabUITests` 为 `com.meijigao.JGSourceBaseLab-$(JGS_DEPENDENCY_MODE).uitests`）
  - `ORGANIZATIONNAME = MeiJiGao`（Xcode 工程 Organization 设为 `MeiJiGao`）
  - `IPHONEOS_DEPLOYMENT_TARGET = 15.0`；`SWIFT_VERSION` 随 Xcode 27.2 模板；`TARGETED_DEVICE_FAMILY = 1,2`
  - `OTHER_LDFLAGS` 追加 `-ObjC`（保证 Objective-C Category 被加载）
  - 如需在 Swift 中直接使用全部头文件，可建 Bridging Header：`#import <JGSourceBase/JGSourceBase.h>`
  - 关闭 `ENABLE_USER_SCRIPT_SANDBOXING = NO`（完整性校验脚本需要在构建阶段写 `.app` 内资源记录，按库 README 配置）
  - 资源 Hash 记录脚本：新增 `JGSScripts/JGSBaseLabIntegrityCheckAfterCompile.sh` 并作为 app target 的 `postBuildScripts`（`Record Integrity Resources Hash`，位于 `Sync Version to Info.plist`、`Modify Build After Compile` 之后、Code Sign 之前）。参照 `JGSScripts/JGSDemoIntegrityCheckAfterCompile.sh`，在 4 种引入方式下自动定位 `JGSourceBase.bundle/JGSIntegrityCheckRecordResourcesHash.sh`（`Framework`/`Pod`/`SPM` 位于 `JGSBaseLab.app/Frameworks/JGSourceBase.framework/JGSourceBase.bundle/`，`Source` 位于 `JGSBaseLab.app/JGSourceBase.bundle/`）并执行，在 `.app` 根目录生成 `JGSAppIntegrityCheckFile.json`（文件名与库 `checkAPPResourcesHash:` 约定一致，随应用一起签名）；`Source` 模式执行后删除产物中的脚本避免泄漏，`Framework`/`Pod`/`SPM` 模式脚本位于已签名的嵌入式 framework 内，保留不删以免破坏 framework 代码签名
- **版本与构建号配置（xcconfig + 编译前/后脚本）**：
  - `JGSBaseLab/Config/AppVersion.xcconfig`（相对 JGSBaseLab 工程根，即 `$SRCROOT/Config/AppVersion.xcconfig`）仅定义应用 Version：
    - `MARKETING_VERSION`：应用 Version 直接读取 `JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig` 的 `MARKETING_VERSION`（不调用 Git；无值时依次回退当前配置值、`1.0.0`）。示例：`MARKETING_VERSION = 1.4.7`。
    - 应用 Build（`CFBundleVersion`）不再由 xcconfig 或系统时间生成，而由编译后脚本按构建产物二进制文件最后修改时间写入，格式 `yyyyMMdd.HHmm`（如 `20261226.0027`）。
  - 新增 `JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh`，作为 app target 的**第一个** Build Phase（`Sync Version xcconfig`，Run Script：`"${SRCROOT}/../JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh"`，位于 Compile Sources 之前；工程已开启 `ENABLE_USER_SCRIPT_SANDBOXING = NO`）：
    - 直接读取 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`（不使用 Git），无值时依次回退当前 `MARKETING_VERSION`、`1.0.0`；
    - macOS 使用 `sed -i ''` 重写 `Config/AppVersion.xcconfig` 的 `MARKETING_VERSION` 行（缺少键时追加），并输出日志（解析到的版本与目标文件路径）。
  - **配置分层**：`AppVersion.xcconfig` 为工程级（Project）base configuration；App Target 仍保留 CocoaPods 生成的 `Pods-JGSBaseLab.debug.xcconfig` / `Pods-JGSBaseLab.release.xcconfig` 作为 target 级配置（继承工程级设置，xcconfig 中不覆盖 Pods 的 `OTHER_LDFLAGS` 等设置）。工程构建配置中不再硬编码 `MARKETING_VERSION`（`project.yml` 的 `MARKETING_VERSION: "1.0.0"` 一并移除）；`CURRENT_PROJECT_VERSION` 不再使用。
  - **本次构建生效（编译后同步）**：Xcode 在构建阶段开始前已读取 xcconfig，仅靠编译前脚本改写要到下一次构建才进入产物 `Info.plist`；因此 `postBuildScripts` 依次执行以下阶段（均位于 Embed Frameworks 之后、Code Sign 之前）：
    1. `Sync Version to Info.plist`（`JGSScripts/JGSBaseLabUpdateInfoPlistVersion.sh`）：读取 `Config/AppVersion.xcconfig` 中刚写入的 `MARKETING_VERSION`，用 `PlistBuddy` 更新 `${TARGET_BUILD_DIR}/${INFOPLIST_PATH}` 的 `CFBundleShortVersionString`（文件或值缺失时跳过并提示，不中断构建）；
    2. `Modify Build After Compile`（`/bin/sh "${SRCROOT}/../JGSScripts/JGSModifyAfterCompile.sh"`，与根工程 `JGSourceBase.xcodeproj` 共用同一脚本）：按 `TARGET_BUILD_DIR` / `INFOPLIST_PATH` / `EXECUTABLE_PATH` 定位构建产物与二进制文件，取二进制文件最后修改时间（`stat -f '%Sm' -t '%Y%m%d.%H%M'`）写入 `CFBundleVersion`（缺失时跳过并提示，不中断构建）；
    3. `Record Integrity Resources Hash`（见上条），确保资源 Hash 记录的是已同步版本/构建号的 `Info.plist`。
    脚本均在签名前执行，产物签名仍有效。每次编译都会更新受版本控制的 `AppVersion.xcconfig`（属于预期变更，不视为脏文件）。
  - 脚本仅使用系统自带 `sh`、`git`、`sed`、`stat`、`PlistBuddy`，不引入任何第三方依赖。
  - **签名配置约束**：脚本运行与构建验证过程不得修改已手动配置的证书、开发团队（`DEVELOPMENT_TEAM`）、描述文件（`PROVISIONING_PROFILE_SPECIFIER`）与授权文件（`CODE_SIGN_ENTITLEMENTS`）等签名设置；验证构建不重写签名字段。`JGSBaseLabUse.sh` 通过 XcodeGen 重新生成工程时以 `Dependencies/*.yml` 为准，执行前须确认脚本配置未覆盖工程中手动修改的签名配置。
- **代码/配置文件头部注释规范**：项目所有代码与配置文件统一采用 Xcode 模板风格头部注释，包含以下要素：
  - 文件名（与磁盘实际文件名一致）；
  - 创建时间与修改时间（精确到分，格式 `yyyy/MM/dd HH:mm`）；
  - 创建/修改人：`梅继高`；
  - 版权声明：`Copyright © 2026 MeiJiGao. All rights reserved.`；
  - 中文功能说明（简述文件职责与用途）。
  - 适用范围：`.swift`、`.strings`、`.xcconfig`、`.sh`/`.py`、`Info.plist`、`project.yml`、`Podfile` 等可注释的代码与配置文件；JSON 等不支持注释的资源文件除外。`.sh`/`.py` 脚本的头部注释紧随 shebang 行。
  - 示例（`.swift`）：
    ```swift
    //
    //  AppDelegate.swift
    //  JGSBaseLab
    //
    //  Created by 梅继高 on 2026/12/18 10:30.
    //  Modified by 梅继高 on 2026/12/18 11:05.
    //  Copyright © 2026 MeiJiGao. All rights reserved.
    //
    //  功能说明：应用入口，负责应用生命周期与主窗口创建。
    ```
- 不引入 Masonry、SDWebImage、IQKeyboardManager、SnapKit 等任何第三方依赖；UI 全部用原生 Auto Layout（`NSLayoutConstraint.activate`）或 `UIStackView`。

### 8.2 目录结构

```
JGSBaseLab/
├── App/
│   ├── AppDelegate.swift
│   ├── SceneDelegate.swift
│   ├── Info.plist
│   └── PrivacyInfo.xcprivacy
├── Core/
│   ├── DesignSystem/
│   │   ├── JGSTheme.swift            # 颜色/字体/圆角/间距 Token（动态颜色）
│   │   ├── JGSComponents.swift       # JGSCard、JGSKeyValueRow、徽标等
│   │   └── JGSPassRateRing.swift
│   ├── Navigation/
│   │   ├── JGSMainTabBarController.swift
│   │   ├── JGSBottomTabBarView.swift        # 自绘底部固定 TabBar
│   │   ├── JGSAdaptiveTabController.swift   # 单栏/50:50 分屏容器
│   │   ├── JGSRightColumnNavigationController.swift # 仅右列 push 的右列独立导航栈
│   │   ├── JGSFeatureRegistry.swift         # 页面注册表
│   │   └── JGSBasePageViewController.swift  # 详情页基类
│   ├── State/
│   │   ├── LabSettings.swift
│   │   ├── PageStateStore.swift
│   │   └── ReportStore.swift
│   └── Localization/L10n.swift
├── Config/
│   └── AppVersion.xcconfig           # 应用 Version（MARKETING_VERSION，编译前脚本更新）
├── Tools/
│   └── generate_assets.py            # 资源生成脚本（按引入方式生成启动 Logo / 渐变背景 / 强调色；构建脚本统一位于仓库根 JGSScripts/）
├── Features/
│   ├── Device/        # D01~D06
│   ├── Interface/     # U01~U04
│   ├── Security/      # S01~S05
│   ├── FoundationLab/ # B01~B05
│   └── Verification/  # V01~V05
├── Verification/
│   ├── Model/         # VerificationCase / Result / Report / Group
│   ├── Engine/        # VerificationEngine、CaseRegistry、VerificationContext
│   ├── Cases/         # Device/Interface/Security/Foundation 用例实现
│   └── Export/        # ReportExporter（JSON + Markdown）
├── Resources/
│   ├── Assets.xcassets    # AppIcon-${type}、LaunchLogo-${type}、Launch 渐变图、演示图片、演示 RSA 密钥
│   ├── LaunchScreen-${type}.storyboard   # 各引入方式独立启动屏（type: Framework / Pod / SPM / Source）
│   ├── zh-Hans.lproj/Localizable.strings
│   └── en.lproj/Localizable.strings
└── SupportingFiles/
JGSBaseLabTests/      # 引擎、模型、纯逻辑用例单测
JGSBaseLabUITests/    # ADP 布局断言
```

### 8.3 关键类职责

| 类 | 职责 | 关键实现点 |
| --- | --- | --- |
| `JGSMainTabBarController` | 5 Tab 根容器 | `UIViewController` 子类（不继承 `UITabBarController`）；持有 5 个 `JGSBaseNavigationController` 子控制器并常驻视图树（仅切换 `isHidden` 以保留状态）；`additionalSafeAreaInsets.bottom = 56` 为底部栏让位；叠加自绘 `JGSBottomTabBarView`（底部固定、等宽 5 项、顶部 0.5pt 分隔线）；切 Tab 仅更新选中态并更新内存中的 `selectedTabIndex`（仅当前会话，不写 `UserDefaults`；应用每次启动默认选中第 1 个 Tab 即设备 Tab）；TabBar 可见性按「当前是否仍处于该 Tab 一级页」判断（单栏：仅一级页；分屏通栏：恒可见；分屏仅左列：仅一级页），仅右列 push 不改变一级页状态，故不隐藏 TabBar |
| `JGSAdaptiveTabController` | 每 Tab 的单栏/分屏容器 | 子控制器：`listVC`、`detailHostVC`（右列容器，承载 `JGSRightColumnNavigationController`）；顶部由外层 `UINavigationController` 提供导航栏；按 §4.2 条件计算 `usesSplitLayout`（含 `duoPortraitSplit` 对 Duo 展开竖屏的控制）；分屏约束：`list.width == detail.width == container.width * 0.5`，中间 0.5pt 分割线；单栏时列表全宽、点击 push 详情；统一管理导航栏 title/rightBarButtonItems；`fullScreenSecondary == false` 时下一级页面仅在右列导航栈 push，并把右列页标题、右侧操作按钮、返回按钮（`nav.right.back.<tab>`）镜像到外层通栏导航栏（通栏模式）或右列独立导航栏（左右分开模式）；点击左列任意行时右列原地更新详情，若右列已 push 则重置为所选页重新生成的 Root；`fullScreenSecondary` 关→开时若右列有二级页则弹回 Root；监听尺寸/姿态/trait/设置变化并调用状态机（§4.7）；`lastSelectedPageID(forTabID:)` 仅内存保存（同一会话内切换 Tab 再返回仍保留该 Tab 上次选中页；应用重启后不恢复、各 Tab 回到默认页，设备 Tab 默认 D01），不写入 `jgs.lab.state.lastPage.*` |
| `JGSRightColumnNavigationController` | 右列独立导航栈（仅右列 push 模式） | `UINavigationController` 子类，嵌入 `detailHostVC`，frame 与右列等宽高；自身导航栏始终隐藏（`setNavigationBarHidden(true, animated: false)`）；导航栈 Root = 当前选中页；`pushViewController` 仅在右列内展示下一级页面，返回只 pop 右列栈；导航项（返回按钮 `nav.right.back.<tab>`、标题、右侧按钮）由 `JGSAdaptiveTabController` 镜像到外层通栏导航栏或右列独立导航栏；切换左列选中行 / 开关关→开时 `popToRootViewController` 并重建所选页 Root |
| `JGSFeatureRegistry` | 页面注册表 | 静态数据：Tab、分组、页面描述（`id/title/subtitle/icon/factory/caseIDs`）；新增页面只改此处 |
| `JGSBasePageViewController` | 功能详情页基类 | 提供滚动容器、`addCard`、`addVerificationSection(pageID:)`、`runCasesForPage()`；自动收集本页用例 ID 并展示状态；`viewWillAppear` 仅当 `navigationController?.topViewController === self` 且不属于 `JGSRightColumnNavigationController` 时才恢复外层/自身导航栏，右列 push 页面由右列导航栏隐藏 + 外层/列头镜像提供导航 chrome |
| `JGSTheme` | 设计 Token | `UIColor { trait in ... }` 动态颜色；所有页面禁止硬编码色值（除品牌渐变、透明） |
| `VerificationEngine` | 用例执行 | `@MainActor` 状态发布；自动用例串行执行并计时、超时控制（`Task` + `Task.sleep` 或带超时的 `withThrowingTaskGroup`）；异常捕获转为 failed；手动/UI 用例按类型处理 |
| `CaseRegistry` | 用例清单 | 集中注册 67 条用例，ID 与附录 A 一一对应；启动时断言无重复 ID |
| `ReportStore` / `ReportExporter` | 报告持久化与导出 | JSON（附录 B schema）、Markdown 模板、20 份上限清理、分享面板 |
| `LabSettings` | 设置模型 | 基于 `JGSUserDefaults`，键前缀 `jgs.lab.settings.`；**仅 UISwitch 类开关键持久化**：`autoObservePosture`（默认 `true`）、`includeManualHint`（默认 `true`）、`unifiedTopNavigation`、`fullWidthTabBar`、`duoPortraitSplit`（默认 `true`，仅 Duo 展开竖屏控制单栏/分屏）、`fullScreenSecondary`（默认 `true`，分屏下次级页全屏切换/仅右列 push）；`selectedTabIndex`（启动默认第 1 个 Tab 即设备 Tab）、`lastSelectedPageID(forTabID:)`（各 Tab 最近选中页，设备 Tab 默认 D01）、`appearance`（默认「跟随系统」）仅内存、当前会话生效，不落盘，应用重启恢复默认；外观通过 `window.overrideUserInterfaceStyle` 立即生效；启动时清理历史遗留键 `jgs.lab.settings.appearance`、`jgs.lab.settings.selectedTabIndex`、`jgs.lab.state.lastPage.*`（开关类键保留） |
| `LabLogConfig` | 日志配置模型 | 与 B05/V04 共用，键前缀 `jgs.lab.log.`；**仅 UISwitch 类开关键持久化**：`isEnabled`（日志总开关，默认关）、`useNSLog`（NSLog 开关，默认关）；`mode`（默认 `.func`）、`level`（默认 `.debug`）、`lengthLimit`（默认 `0`）、`truncating`（默认 `.middle`）仅内存、当前会话生效并同步 V04/B05 与 `JGSLogger`，不落盘，应用重启恢复默认；启动时清理历史遗留键 `jgs.lab.log.mode`、`jgs.lab.log.level`、`jgs.lab.log.lengthLimit`、`jgs.lab.log.truncating`（开关类键保留） |
| `PageStateStore` | 页面状态缓存 | 按页面 `id` 缓存输入内容与滚动偏移（仅当前会话/页面生命周期内，不落盘；Tab 切换/旋转后恢复；应用重启后不恢复）；「清除页面缓存」清空 |

### 8.4 分屏与导航实现要点（防踩坑清单）

1. **不要用 `UISplitViewController`**：自定义容器 + 外层单个导航控制器（仅右列 push 时右列另有 `JGSRightColumnNavigationController`，其自身导航栏始终隐藏）是满足「通栏顶栏 + 底部固定 TabBar + 精确 50/50」的最稳方案。
2. Tab 控制器**不要放进**任何分屏容器中；TabBar 始终属于 `JGSMainTabBarController`，位于最外层底部。
3. **不要依赖系统 `UITabBarController` 的底部 TabBar**：iPadOS 18+/27 下即使设置 `mode = .tabBar`、`tabBarMinimizeBehavior = .never`，标签栏仍位于顶部；必须隐藏系统 TabBar，使用自绘 `JGSBottomTabBarView`，否则无法满足「底部固定、不转侧边栏/顶部」的要求（M1 已在 iPad Pro 13 英寸 / iOS 27.2 模拟器实测确认）。
4. 分屏时容器自身铺满 Tab 内容区，`additionalSafeAreaInsets` 由导航栏自动注入；右列内容若要复刻 Demo 的「全宽绘制 + 安全区裁切」，必须约束到 `view.safeAreaLayoutGuide` 并 `clipsToBounds = true`，否则会被左列盖住。
5. **顶部导航两种模式**：`unifiedTopNavigation == true` 时由外层 `UINavigationController` 提供一条通栏导航栏；`false` 且分屏时调用 `setNavigationBarHidden(true, animated: false)` 隐藏外层栏，左右列分别放置 `JGSColumnHeaderView`（内含与系统导航栏等高的 `UINavigationBar`，高度取外层系统导航栏实测高度；顶部偏移优先取外层系统导航栏可见时的实测 `minY` 并缓存（忽略启动/切换动画的中间帧）；隐藏状态下若 SafeArea 顶部高度大于栏高且差值小于 SafeArea 顶部（iPhone Duo 展开竖屏 82 − 58 = 24pt，SafeArea 顶部包含导航栏），用「SafeArea 顶部 − 系统导航栏高度」还原真实偏移，否则使用 SafeArea 顶部高度（iPad 32pt），SafeArea 顶部为 0 时回退使用缓存的系统导航栏偏移（iPhone Duo 展开横屏 24pt）；背景高度 = 顶部偏移 + 系统导航栏高度，宽度随列宽 50%，保证独立栏与通栏系统栏 `frame` 完全一致），内容宿主容器顶部约束在「列顶」与「列头底部」间切换。被全屏 push 的页面在 `JGSBasePageViewController.viewWillAppear` 中重新显示外层导航栏（仅当 `navigationController.topViewController === self` 且不属于右列导航控制器，避免右列子控制器误调用），返回根容器时 `viewWillAppear` 再按开关隐藏并恢复列头。
6. **TabBar 两种宽度与可见性**：`JGSMainTabBarController` 持有自绘 TabBar，通过 `leading + trailing(=view.trailing / view.centerX)` 约束在「整屏通栏」与「左列 50%」间切换；可见性 = 单栏 ? 是否一级页 : (通栏 ? true : 当前是否仍处于该 Tab 一级页)。仅右列 push 时页面在右列独立导航栈内，左列仍在列表根页，故「是否一级页」保持为真、TabBar 不隐藏；全屏 push 时按原规则判断。通过成为各 Tab 外层导航控制器的 `UINavigationControllerDelegate`，在 `willShow`（push 动画开始前）与 `didShow` 以及 `LabSettings.didChangeNotification`、`JGSAdaptiveTabController.layoutDidChangeNotification` 时更新；通栏可见时为窗口底部增加 56pt `additionalSafeAreaInsets`，仅左列可见时只给左列列表 `additionalSafeAreaInsets.bottom = 56`，其余情况归零，避免隐藏后残留底部空白。
7. 外屏贴顶：导航栏顶部若低于 `safeAreaInsets.top`（即存在空隙），用导航栏背景色补齐到屏幕顶端；直板机差值为 0 时跳过，避免重复绘制。
8. 姿态/尺寸变化可能连续触发多次通知，统一合并到下一次 runloop 刷新（如 `setNeedsLayout` + 去重标记），避免布局抖动与重复刷新。
9. 二级页（V02、V03、V04、V05）在**全屏切换**（`fullScreenSecondary == true`，默认）下 push 时 `hidesBottomBarWhenPushed` 保持默认并交由 §4.3 可见性规则处理：分屏态下二级页全屏覆盖，返回后容器仍保持原分屏与选中项；`JGSBasePageViewController.viewWillAppear` 负责恢复外层导航栏。**仅右列 push**（`fullScreenSecondary == false`）下下一级页面只在右列导航栈内展示，不向 Tab 外层 `UINavigationController` push。
10. 所有颜色使用 `UIColor { trait in }` 动态构造；`UIImage` 使用 `withRenderingMode(.alwaysTemplate)` 或提供深色资源，不从 `CGColor` 取色。
11. 使用 `JGSWindowSize()`/`JGSKeyWindow()` 获取几何，不使用 `UIScreen.mainScreen.bounds`（多窗口与折叠态下会拿错）。
12. iPhone Duo 外屏（折叠态）由系统提供悬浮 `BackButton`（位于导航栏子树之外），标题呈左对齐样式；UI 测试查找返回按钮应兼容两条路径：`navigationBars["nav.<tab>"].buttons.element(boundBy: 0)` 或 `buttons["BackButton"]`。
13. **右列导航栏必须隐藏**：`JGSRightColumnNavigationController` 初始化及每次 `viewWillAppear` 均调用 `setNavigationBarHidden(true, animated: false)`；右列下一级页面的标题、右侧操作按钮与返回按钮（`nav.right.back.<tab>`）只能镜像到外层通栏导航栏（通栏模式）或右列独立导航栏（左右分开模式），不得出现第三条可见导航栏或重复返回按钮。
14. **`JGSBasePageViewController.viewWillAppear` 对右列导航控制器不得显示外层/自身导航栏**：当 `navigationController is JGSRightColumnNavigationController`（或 `navigationController?.topViewController !== self`）时直接返回，不得 `setNavigationBarHidden(false)`、不得改写外层 `navigationItem`；只有位于外层 Tab 导航栈栈顶的全屏页面才恢复外层导航栏。
15. **仅右列 push 时外层 Tab 导航栈不变**：外层 `UINavigationController.viewControllers` 始终只含 `JGSAdaptiveTabController` 根容器；`back`（`nav.right.back.<tab>`）只调用右列导航控制器的 pop，不触发外层 `popViewController`。
16. **左列点击重置 Root**：仅右列 push 后点击左列任意行（包括当前已选中行）都必须把右列导航重置为所选页面重新生成的 Root（`setViewControllers([newRoot], animated: false)` 或先 pop 再替换 Root），清空已 push 的二级页并让返回按钮消失；不能只更新右列 Root 内容而残留旧二级页。
17. **`duoPortraitSplit` 判定范围**：只对可折叠设备（`JGSDevice.isFoldableDevice`）展开竖屏（窗口高 > 宽、常规宽度、宽 ≥ 600pt）生效；iPhone Duo 横屏恒为分屏、开关不影响；折叠态外屏、直板机、iPad，以及 Duo 展开但宽度 < 600pt 的形态均保持原有单栏判断，不能把所有 iPad 竖屏误降级为单栏。
18. **`fullScreenSecondary` 适用范围**：仅影响分屏布局下的下一级页面，单栏布局不受影响；关闭时右列导航栈仍为每 Tab 常驻，切回开启且右列有二级页时必须 `popToRootViewController` 弹回 Root，并同步刷新镜像到外层/右列导航栏的标题、右侧按钮与返回按钮。
19. **xcconfig 工程级与 Pods target 级分层**：`Config/AppVersion.xcconfig` 配置在工程（Project）级 base configuration；App Target 的 target 级配置仍为 CocoaPods 生成的 `Pods-JGSBaseLab.debug.xcconfig` / `Pods-JGSBaseLab.release.xcconfig`，不要用 `AppVersion.xcconfig` 覆盖 Pods 的 `OTHER_LDFLAGS` 等设置；同时移除 `project.pbxproj` / `project.yml` 中硬编码的 `MARKETING_VERSION`，避免覆盖 xcconfig 注入值；`AppVersion.xcconfig` 仅保存 `MARKETING_VERSION`，不保存 Build。
20. **Version/Build 本次构建生效**：`JGSBaseLabUpdateVersionXcconfig.sh` 必须是 app target 的第一个 Build Phase（Compile Sources 之前），只同步 `MARKETING_VERSION`（直接读取 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`，不使用 Git；无值时依次回退当前值、`1.0.0`）；由于 Xcode 在构建阶段开始前已读取 xcconfig，必须由 `postBuildScripts` 中位于 Embed Frameworks 之后、Code Sign 之前的两个脚本把本次值写入构建产物 `Info.plist`：`JGSBaseLabUpdateInfoPlistVersion.sh` 写 `CFBundleShortVersionString`，随后调用根工程同步脚本 `JGSScripts/JGSModifyAfterCompile.sh` 按构建产物二进制文件最后修改时间（`yyyyMMdd.HHmm`）写 `CFBundleVersion`；其后紧接资源 Hash 记录脚本，保证记录的是已同步版本/构建号的 `Info.plist`。不得依赖“下一次构建生效”；每次编译都会改写受版本控制的 `Config/AppVersion.xcconfig`（属于预期变更）；macOS 下 `sed -i` 必须写为 `sed -i ''`；脚本缺失产物或值时应跳过并提示、不得中断构建；产物 `CFBundleShortVersionString` 必须等于 `AppVersion.xcconfig` 中写入的 `MARKETING_VERSION`，`CFBundleVersion` 必须等于产物二进制文件最后修改时间的 `yyyyMMdd.HHmm` 值。
21. **点击状态不得落盘（仅 UISwitch 类开关设置持久化）**：只允许将 `LabSettings.autoObservePosture`、`includeManualHint`、`unifiedTopNavigation`、`fullWidthTabBar`、`duoPortraitSplit`、`fullScreenSecondary`（`jgs.lab.settings.*`），`LabLogConfig.isEnabled`、`useNSLog`（`jgs.lab.log.*`），以及 D03 姿态监听开关（`jgs.lab.device.d03.observe`）写入 `UserDefaults`；`LabSettings.selectedTabIndex`、`LabSettings.lastSelectedPageID(forTabID:)`、`LabSettings.appearance` 与 `LabLogConfig.mode`/`level`/`lengthLimit`/`truncating` 必须仅保存在内存（当前会话生效），不得落盘，应用启动不得从 `UserDefaults` 恢复上次点击选中的 Tab/菜单行/分段或选项按钮，均回到默认初始值（第 1 个 Tab 即设备 Tab、设备 Tab 默认 D01、外观「跟随系统」、日志模式 `func`、级别 `debug`、长度限制 0、截断方式 `middle`）；启动时清理历史遗留的旧键 `jgs.lab.settings.appearance`、`jgs.lab.settings.selectedTabIndex`、`jgs.lab.state.lastPage.*`、`jgs.lab.log.mode`、`jgs.lab.log.level`、`jgs.lab.log.lengthLimit`、`jgs.lab.log.truncating`，避免旧版本残留恢复；报告历史/索引（`ReportStore`）、演示 UserDefaults/Keychain 数据与 B01/B02 演示键索引、Documents 导出报告保持原持久化，不受此限制。
22. **完整性校验资源 Hash 记录**：`JGSScripts/JGSBaseLabIntegrityCheckAfterCompile.sh` 必须位于资源打包与版本同步之后、Code Sign 之前；在 4 种引入方式下自动查找 `JGSourceBase.bundle/JGSIntegrityCheckRecordResourcesHash.sh`（`Frameworks/JGSourceBase.framework/JGSourceBase.bundle/` 或根目录 `JGSourceBase.bundle/`）并执行，在 `.app` 根目录生成非空 `JGSAppIntegrityCheckFile.json`；执行记录脚本时显式传入当前 `BUILT_PRODUCTS_DIR`/`PRODUCT_NAME`；不得删除嵌入式 framework 内已签名的脚本（仅删除 app 根目录 bundle 内脚本），保证构建产物 `codesign --verify --deep --strict` 通过；记录文件中 `Info.plist` 的版本/构建号须与产物一致。

### 8.5 测试要求

| 测试 | 范围 | 要求 |
| --- | --- | --- |
| 单元测试 `JGSBaseLabTests` | VerificationEngine、CaseRegistry（ID 唯一性、数量 67）、ReportExporter（JSON/Markdown 快照字段）、PageStateStore、LabSettings、LabLogConfig | 通过率 100%；纯逻辑用例（JSON、集合、Base64、AES 往返等）可脱离 UI 单测；`duoPortraitSplit`、`fullScreenSecondary` 默认值 `true` 与持久化/变更通知可单测；仅 UISwitch 类开关落盘，`selectedTabIndex`/`lastSelectedPageID`/`appearance` 与 `LabLogConfig.mode`/`level`/`lengthLimit`/`truncating` 不落盘、启动清理历史遗留旧键可单测 |
| UI 自动化 `JGSBaseLabUITests` | ADP-01 ~ ADP-09 + 页面全量冒烟 + 新增行为扩展用例 | 在 iPhone、iPad、iPhone Duo 模拟器上断言几何、顶部通栏/左右分开切换、底部通栏/仅左列切换、非分屏与仅左列时次级页隐藏 TabBar、状态保持（仅会话内）、非开关点击状态重启不恢复（仅开关持久化）、滚动不收起；并覆盖 25 页打开、无原始 key 泄漏与验证中心一键运行导出。新增扩展用例：`testDuoPortraitSplitToggle`（Duo 展开竖屏：默认 50/50 分屏 → 关闭「iPhone Duo 竖屏左右分屏」后收为单栏：左列列表全宽、右列详情消失、TabBar 全宽且仅一级页可见；单栏点击 V04 push 全屏详情（全宽、标题「设置」、隐藏 TabBar）；在详情内重新开启开关 → 恢复 50/50 分屏与整屏 TabBar；竖屏内不依赖设备旋转）、`testDuoPortraitSplitDisabledLandscapeRotation`（接续关闭开关状态：旋转横屏仍 50/50 分屏、转回竖屏恢复单栏并还原开关；当环境不支持 `XCUIDevice` 旋转 Duo 内屏时以 `XCTSkip` 跳过横竖屏断言）与 `testRightPaneSecondaryPushAndLeftReset`（关闭「次级页全屏切换」后右列 push：`detail.<page>` 宽度 ≈ 窗口 50%、minX ≈ 窗口中线、左列列表仍可见；返回按钮 `nav.right.back.<tab>` 存在于通栏/右列独立导航栏，右列自身导航栏隐藏，点击后仅返回右列 Root；左列点击任意行后右列二级页消失并显示所选页 Root、返回按钮消失；外层 Tab 导航栈不变；仅左列模式下右列 push 不隐藏左列底部 TabBar；开关关→开时右列弹回 Root）与 `testNonSwitchClickStateNotPersistedAcrossRelaunch`（位于 `JGSBaseLabUITests/JGSAdaptiveLayoutUITests.swift`：先以 `-JGSBaseLabResetState` 启动清理磁盘状态并退出；不带该参数启动后切换 Tab（安全 Tab）、选中 S02、进入实验室 Tab 的 V04 修改外观分段（深色）、日志模式/级别/截断分段并关闭「iPhone Duo 竖屏左右分屏」开关；退出后再次不带参数启动，断言 TabBar 回到设备 Tab 且仅设备 Tab 选中、设备列表默认选中 D01 并展示 D01、安全 Tab 回到 S01（非 S02）、V04 外观/日志模式/级别/截断回到默认分段且非修改后分段、`v04.switch.duoPortraitSplit` 保持关闭（"0"）；用例结束清理标准 UserDefaults） |
| 构建产物与版本配置验证 | `Config/AppVersion.xcconfig`、`JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh`、`JGSScripts/JGSBaseLabUpdateInfoPlistVersion.sh`、`JGSScripts/JGSModifyAfterCompile.sh`、`JGSScripts/JGSBaseLabIntegrityCheckAfterCompile.sh`、构建产物 `Info.plist` 与 `JGSAppIntegrityCheckFile.json` | 验证单次构建产物 `Info.plist` 的 `CFBundleShortVersionString` 等于 `AppVersion.xcconfig` 的 `MARKETING_VERSION`（直接来自 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`，不使用 Git；无值时依次回退当前值/`1.0.0`），`CFBundleVersion` 等于产物二进制文件最后修改时间 `yyyyMMdd.HHmm`，无需二次构建；工程级与 Pods target 级配置分层正确、无硬编码版本覆盖；`.app` 根目录生成 `JGSAppIntegrityCheckFile.json` 且记录内容中 `Info.plist` 版本/构建号与产物一致，构建产物签名有效；`Source` 模式删除根目录 bundle 脚本、`Framework`/`Pod`/`SPM` 模式保留 framework 内脚本且签名有效 |
| 手工走查 | 适配矩阵（7.6）、可访问性、深色模式 | 按第 10 章验收清单逐项打勾并留 screenshot |
| 真机 | 至少 1 台 iPhone、1 台 iPad；iPhone Duo 真机可用时补测 | 性能与安全键盘、完整性校验、RSA/AES 结果以真机为准 |

---

## 9. App Store 上架方案

### 9.1 应用基本信息

| 项目 | 内容 |
| --- | --- |
| App 名称（30 字符内） | `JGSBase Lab` |
| 副标题（30 字符内） | `JGSourceBase 功能实验室` |
| Bundle ID | `com.meijigao.JGSourceBaseLab-Pod` |
| SKU | `jgsbaselab-ios-001` |
| 主语言 | 简体中文 |
| 分类 | 主要：开发者工具（Developer Tools）；次要：效率（Utilities） |
| 年龄分级 | 4+ |
| 价格 | 免费（无内购） |
| 版权 | `© 2026 MeiJiGao` |
| 支持 URL | 仓库 Issue 页（或项目主页） |
| 隐私政策 URL | 独立静态页面（可从仓库 README 或 Pages 托管），说明不收集数据 |
| 版本号 | Version 取 `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`（当前 `1.4.7`，经 `Config/AppVersion.xcconfig` 同步），Build 为构建产物二进制文件最后修改时间 `yyyyMMdd.HHmm`（见 §8.1） |

### 9.2 元数据草稿

- **推广文本**：把 JGSourceBase 的 10 个模块装进口袋：设备与折叠姿态、安全键盘、AES/RSA、完整性校验，67 条用例一键自检并导出报告。
- **描述（结构）**：
  1. 首段定位：JGSBase Lab 是开源组件库 JGSourceBase 的官方配套验证应用，离线可用、无账号、无广告。
  2. 功能分点：设备信息与折叠姿态、界面组件实验室、安全工具（AES/RSA/Hash/Base64/安全键盘/完整性校验）、数据与基础能力（Keychain/UserDefaults/JSON/日志/文件）、验证中心与报告导出。
  3. 适配：iPhone、iPad、iPhone Duo；单栏与左右等分分屏；浅色/深色。
  4. 隐私：不收集任何数据，所有运算在本机完成。
  5. 开源说明：基于 MIT 协议的 JGSourceBase。
- **关键词（100 字符内，逗号分隔）**：`JGSourceBase,JGS,开发者工具,设备信息,折叠屏,安全键盘,加解密,完整性校验,Keychain,JSON,调试工具`
- **What's New（1.4.7）**：首个版本：覆盖 JGSourceBase 10 个子模块、67 项验证用例、验证报告导出、iPad 与 iPhone Duo 50/50 分屏适配；新增 iPhone Duo 竖屏左右分屏开关（可切换单栏/双屏）、分屏次级页「全屏切换 / 仅右列 push」开关与左列点击重置右列导航，应用 Version 随 JGSourceBase 版本自动同步、Build 为构建产物二进制文件最后修改时间。
- **技术支持/审核备注**：见 9.5。

### 9.3 截图与预览

| 规格 | 必选 | 建议截图（5 张） |
| --- | --- | --- |
| iPhone 6.9 英寸（1320×2868 或 1290×2796，以 App Store Connect 当前要求为准） | 必需 | 设备概览、姿态与折叠、50/50 分屏界面（若有 iPhone 截图限制则用单栏演示）、安全键盘、验证报告 |
| iPad 13 英寸（2064×2752） | 必需 | 分屏验证中心、AES 加解密、JSON 转换、安全键盘、报告详情 |
| iPhone Duo（如 App Store Connect 提供对应尺寸） | 可选 | 展开态 50/50 分屏 + 折叠态单栏各 1 张 |

截图需使用真实界面渲染（非拼贴概念图），统一品牌浅色或深色主题，每张顶部加一句短文案说明。可附 30 秒预览视频（可选）。

### 9.4 隐私与合规清单

**App Privacy（营养标签）**：选择「Data Not Collected / 不收集数据」；不追踪（No Tracking）；无第三方 SDK 收集行为。

**`PrivacyInfo.xcprivacy`（主 Target 必须包含）**：
- `NSPrivacyTracking = false`；`NSPrivacyTrackingDomains` 为空；`NSPrivacyCollectedDataTypes` 为空数组。
- `NSPrivacyAccessedAPITypes` 按实际代码扫描结果声明，常见项：
  - `NSPrivacyAccessedAPICategoryUserDefaults` → 原因 `CA92.1`（读写应用自身偏好设置）。
  - `NSPrivacyAccessedAPICategoryFileTimestamp` → `C617.1`（如读取文件属性/时间戳）。
  - `NSPrivacyAccessedAPICategoryDiskSpace` → `E174.1`（如读取磁盘容量）。
  - `NSPrivacyAccessedAPICategorySystemBootTime` → `35F9.1`（如获取开机时间）。
- 上架前运行 `JGSScripts/JGSFindPrivacyAPIUsage.sh` 扫描本工程，逐项核对，避免遗漏导致审核被拒或警告邮件；库自身 `JGSourceBase.bundle` 已带 `PrivacyInfo.xcprivacy`，主 Target 仍需单独声明应用层使用。

**权限**：Info.plist 不添加 Camera / Microphone / Location / Photos / Contacts / Tracking / Notification 等用途描述；不出现权限弹窗。

**出口合规（加密）**：
- 应用包含本地 AES/RSA 演示代码，但不存在网络传输功能，仅用于本地数据保护与算法演示。
- 上架前在 App Store Connect 完成出口合规问卷，并保持 `Info.plist` 的 `ITSAppUsesNonExemptEncryption` 与问卷结论一致：若结论为符合豁免，设为 `NO`；若问卷判定需提交自分类/CCATS，则按 Apple 指引提交，不得自行假设豁免。该项列为提审前确认项（见第 11 章开放问题 Q1）。

**不得出现的内容**：真实密钥、第三方品牌 logo、Apple 未授权图标、测试账号、"越狱绕过"等引导性文案。

### 9.5 审核风险与应对

| 风险 | 规则依据 | 应对 |
| --- | --- | --- |
| 被认为功能过于简单（仅演示用按钮集合） | App Review 4.2 Minimum Functionality | 强调完整工具属性：25 个功能页、67 条用例、一键回归、报告导出与历史管理；审核备注说明这是开源库的配套验证工具，并提供操作路径 |
| 被质疑使用私有 API 或越狱绕过 | 2.5.1 / 2.5.2 | 只用 JGSourceBase 公开 API 与系统公开框架；越狱检测仅展示检测结果，无任何绕过或提权行为；不下载/执行代码 |
| 加密演示触发出口合规疑问 | 出口合规 | 审核备注说明加解密仅在本地演示标准算法、不传输数据、不提供加密通信能力；按问卷要求提交材料 |
| 安全键盘导致审核无法输入 | 可用性 | 审核备注提供关闭入口：不打开安全键盘页面时全部使用系统键盘；页面内可切换演示配置并退出 |
| 完整性校验被误判为反调试/反审核 | 2.5.1 | 仅校验应用自身资源 Hash 并在页面展示，不阻止运行、不检测调试器、不退出应用、不混淆代码 |
| 隐私标签与实际不符 | 5.1.1 / 隐私清单 | 严格不采集、不联网上传；上架前脱机验证抓包无请求 |

### 9.6 审核备注（Review Notes）草稿

```
JGSBase Lab 是开源 iOS 组件库 JGSourceBase（MIT 协议）的配套功能验证工具，用于在真机上体验并自检该库的 10 个子模块。应用完全离线运行：无账号、无服务器、无内购、无广告、无第三方统计或崩溃 SDK，不收集任何用户数据。

验证路径：
1. 底部 5 个标签页对应：设备、界面、安全、基础、实验室（验证中心与设置）。
2. 「实验室」→「一键运行全部」会执行内置验证用例；自动用例在进程内断言，UI 用例标记为跳过（需在 Xcode UI 测试中执行），6 条手动用例可进入详情标记通过/失败。
3. iPad 及 iPhone Duo 展开态：每个标签页默认使用左右各 50% 的分屏布局，顶部为一条通栏导航栏，底部标签栏保持不变（未转换为侧边栏）；在设置中可分别切换 iPhone Duo 竖屏单栏/分屏、次级页全屏切换/仅右列 push。
4. 安全键盘演示：在「安全」→「安全键盘」页，输入框弹出应用内自定义键盘；不使用该页面时全应用均为系统默认键盘。
5. 加密演示：AES/RSA/Hash/Base64 均在本机内存或沙盒临时文件完成，用于算法演示；应用不进行任何网络传输。
6. 完整性校验页仅展示安装包资源 Hash 比对结果，不阻止应用运行，不检测调试器。

如需演示特定能力（折叠姿态、安全键盘、报告导出），可按上述路径复现；所有演示数据均为内置示例数据。
```

### 9.7 提审前检查清单

- [ ] Release Archive（Xcode 27.2）无警告级错误；`IPHONEOS_DEPLOYMENT_TARGET = 15.0`
- [ ] 构建产物版本号符合规则：`CFBundleShortVersionString` == `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`（当前 `1.4.7`），`CFBundleVersion` 为构建产物二进制文件最后修改时间 `yyyyMMdd.HHmm`（编译后脚本同步，本次构建生效）
- [ ] 真机与模拟器矩阵、深色模式、中英文走查通过（第 10 章）
- [ ] 67 条用例在 iPad 与 iPhone 上全部运行，自动用例 100% 通过，UI 用例通过
- [ ] 抓包确认应用无任何网络请求（除用户点击仓库链接打开浏览器）
- [ ] 隐私清单扫描完成并补齐 `PrivacyInfo.xcprivacy`
- [ ] 完成出口合规问卷并设置 `ITSAppUsesNonExemptEncryption`
- [ ] 5 张 iPhone 6.9" + 5 张 iPad 13" 截图，符合尺寸且无敏感信息
- [ ] App 图标（1024、无透明通道、无圆角，更新后的深蓝霓虹「JG」图标）与启动页（深海军蓝底 + 青色/紫色光晕渐变 `#0A1238 → #050A1E`）就绪
- [ ] 隐私政策 URL 可访问；支持 URL 可访问
- [ ] 审核备注已填写；Build 已上传并通过 App Store Connect 机审
- [ ] 开启「手动发布」，审核通过后人工发布

---

## 10. 里程碑与任务拆分（AI 编码执行顺序）

| 阶段 | 交付物 | 完成定义（DoD） |
| --- | --- | --- |
| M0 工程骨架 | `JGSBaseLab` 工程 + Podfile + 资源（AppIcon、LaunchScreen、品牌色）+ `PrivacyInfo.xcprivacy` 初稿 + `Config/AppVersion.xcconfig` + `JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh`（app target 第一个 Build Phase，仅同步 `MARKETING_VERSION`）+ `JGSScripts/JGSBaseLabUpdateInfoPlistVersion.sh`（同步 Version 到 Info.plist）+ 调用 `JGSScripts/JGSModifyAfterCompile.sh`（同步 Build 为二进制文件最后修改时间）+ `JGSScripts/JGSBaseLabIntegrityCheckAfterCompile.sh`（资源打包后记录资源 Hash） | Xcode 27.2 编译通过；iOS 15 模拟器运行；`JGSourceBase` 可调用；构建产物 `CFBundleShortVersionString == JGSourceBase.xcconfig 的 MARKETING_VERSION`（当前 `1.4.7`）、`CFBundleVersion` 为产物二进制文件最后修改时间 `yyyyMMdd.HHmm`（编译后脚本同步，本次构建生效） |
| M1 设计系统与导航 | `JGSTheme`、通用组件、`JGSMainTabBarController`、`JGSAdaptiveTabController`、`JGSRightColumnNavigationController`、`JGSFeatureRegistry`、5 个 Tab 空列表页 | iPhone 单栏、iPad 50/50 分屏、顶部通栏/左右分开开关、底部通栏/仅左列开关、iPhone Duo 竖屏单栏/分屏开关（`duoPortraitSplit`，横屏恒分屏）、次级页全屏切换/仅右列 push 开关（`fullScreenSecondary`，含导航项镜像、`nav.right.back.<tab>`、左列点击重置 Root、关→开弹回 Root）与次级页隐藏规则全部达标；旋转/折叠切换状态正确；iPhone Duo 模拟器与 iPad 通过基础几何检查 |
| M2 功能页面 | 设备 6 页、界面 4 页、安全 5 页、基础 5 页，共 20 个功能页 | 每页演示区可交互；关联验证区展示用例状态；第 5 章验收要点逐条满足 |
| M3 验证中心 | 用例模型、`VerificationEngine`、67 条用例、报告导出、V01~V03 | 一键运行完成；自动用例 52 条通过率 100%（真机+iPad）；JSON/Markdown 导出可解析；历史记录与 20 份上限清理生效 |
| M4 设置与打磨 | V04/V05、中英文、深色、Dynamic Type、可访问性、空/错态 | 第 7 章 NFR 达标；泄漏与性能检查通过；第 10 章验收清单（除上架项）全部勾选 |
| M5 上架 | 截图、元数据、审核备注、Archive、TestFlight 内测、提审 | App Store Connect 资料完整；TestFlight 通过；提交审核 |

**建议实现顺序**：M1 的适配容器先于业务页面完成（所有页面都依赖其布局约定）；验证引擎与页面并行开发，但每条用例在对应页面完成时同步补齐；ADP 的 UI 测试在 M1 结束时先写 3 条（50/50、通栏、TabBar 位置）作为回归基线。

---

## 11. 风险、开放问题与验收总表

### 11.1 开放问题（提审前需确认）

| 编号 | 问题 | 影响范围 | 建议处理 |
| --- | --- | --- | --- |
| Q1 | 出口合规问卷最终结论（是否豁免） | Info.plist 与提审材料 | 由开发者按 Apple 最新问卷填写，文档不预设法律结论 |
| Q2 | iPhone Duo 真机/模拟器是否可用、展开态竖屏的实际 SizeClass 与宽度 | 分屏阈值 600pt 与 ADP 用例 | 用 `JGSWindowSize().width >= 600` 判定；真机实测后如需调整只改阈值常量 |
| Q3 | App Store Connect 是否要求 iPhone Duo 专属截图尺寸 | 上架资料 | 提交时以 ASC 实际提示为准，必要时补充 |
| Q4 | 仓库链接与隐私政策托管地址 | 元数据 | 使用 GitHub Pages 或仓库内 `docs/privacy.html` 托管 |
| Q5 | 演示用 RSA 密钥对生成方式与存放 | S02、安全合规 | 构建前离线生成 2048 位演示密钥随包打包，备注「仅演示」 |

### 11.2 主要风险

| 风险 | 等级 | 缓解 |
| --- | --- | --- |
| 自定义分屏容器在系统升级后与新的导航条/TabBar 行为冲突（iOS 26/27 Liquid Glass、最小化行为） | 高 | 所有新 API 用 `@available` + 编译期条件隔离；iOS 26+ 显式关闭 TabBar 收起；UI 测试锁定几何断言 |
| 完整性校验脚本接入后 App Store 重打包导致校验失败 | 中 | 按 JGSIntegrityCheck 文档配置黑白名单并验证 App Store 导出包（Release 归档后校验，而非仅 Debug） |
| 安全键盘拦截输入导致审核阻塞 | 中 | 仅该页面启用；审核备注给出路径；页面可返回 |
| 67 条用例与页面 API 不一致 | 中 | 用例调用库公开 API 并在 CI/单测中校验 ID 与数量；页面完成即补用例 |
| 审核 4.2 最低功能 | 中 | 强化工具属性、报告导出、25 个页面内容与适配验证能力；审核备注详述路径 |

### 11.3 验收总表

| # | 验收项 | 通过标准 |
| --- | --- | --- |
| A1 | 工程与依赖 | Xcode 27.2 编译通过；最低 iOS 15.0；仅依赖 JGSourceBase 及传递依赖 |
| A2 | Tab 结构 | 底部 5 Tab：设备/界面/安全/基础/实验室；TabBar 按 §4.3 可见性规则展示（通栏恒可见；单栏/仅左列仅一级页可见）；不转侧边栏/顶部标签 |
| A3 | 形态适配 | iPad（横竖屏）、iPhone Duo 展开态横屏与竖屏默认 50/50 分屏（竖屏可用开关降级单栏）；iPhone 与 Duo 折叠态单栏；右列 push 与左列重置正确；窗口变化状态保持 |
| A4 | 导航栏 | 分屏单条通栏导航；不收起、不转侧边栏、不转顶部标签；Duo 外屏贴顶无空隙 |
| A5 | 功能页面 | 25 页全部可进入；每页演示功能可用、结果实时；第 5 章验收要点全部满足 |
| A6 | 验证中心 | 67 条用例注册完整；一键运行 ≤ 10s（自动部分）；结果统计正确；手动标记生效 |
| A7 | 报告导出 | JSON 可解析且字段完整；Markdown 可读；导出文件不含密钥/明文敏感信息 |
| A8 | 性能稳定 | 冷启动 ≤ 1.5s；页面切换 ≤ 200ms；无崩溃、无泄漏、无强制解包崩溃 |
| A9 | 主题与本地化 | 深浅色完整；中英文完整；Dynamic Type XXL 不破版 |
| A10 | 隐私合规 | 无网络请求；无敏感权限；隐私清单齐全；App Privacy 为不收集 |
| A11 | 上架资料 | 图标、启动页、截图、元数据、审核备注、合规问卷全部就绪 |
| A12 | 测试 | 单测通过；ADP UI 测试 9 条通过；手工矩阵走查通过 |

---

## 附录 A：67 条验证用例清单

> 类型：A = automated（进程内断言）、U = uiTest（XCUITest）、M = manual（人工确认）。  
> 所有断言消息用中文（英文环境走本地化键），`actual` 只记录脱敏摘要。

### A.1 设备（15）

| 编号 | 用例 | 类型 | 判定摘要 |
| --- | --- | --- | --- |
| DEV-01 | 设备标识完整 | A | `deviceMachineIdentifier`、`deviceMachine` 非空；`deviceMachine` 符合 `iPhoneX,Y` / `iPadX,Y` 格式 |
| DEV-02 | 机型市场名识别 | A | `deviceModel` 非空且不为 `Unknown`/`iPhone`/`iPad` 占位值 |
| DEV-03 | 模拟器标识来源 | A | 模拟器下 `deviceMachineIdentifier == SIMULATOR_MODEL_IDENTIFIER`；真机下 `== deviceMachine` |
| DEV-04 | 应用信息字段完整 | A | `bundleId` 等于主 Bundle ID；`appVersion`/`buildNumber`/`sysUserAgent` 非空 |
| DEV-05 | 窗口与屏幕几何 | A | `JGSWindowSize()` 各分量 > 0；`JGSKeyWindow()` 非空且尺寸与窗口一致 |
| DEV-06 | 安全区合法 | A | `safeAreaInsets` 四边 ≥ 0；top+bottom ≤ 窗口高度；left+right ≤ 窗口宽度 |
| DEV-07 | 折叠能力判定 | A | 非折叠设备：`isFoldableDevice == false` 且 `currentPosture == JGSDevicePostureUnknown` |
| DEV-08 | 姿态监听启停 | A | 调用 `startObservingPostureChanges` 两次不崩溃；`stopObservingPostureChanges` 后可再次开启；重复启停 10 次无异常 |
| DEV-09 | 姿态通知结构 | A | `start` 后读取当前姿态；`postureString` 非空；`currentHingeAngle` 为有限数；`currentHingeStatus` 为合法枚举 |
| DEV-10 | 越狱检测枚举合法 | A | `isDeviceJailbroken` 仅返回 `JGSDeviceJailbrokenNone` 或 `JGSDeviceJailbrokenIsBroken`；模拟器下为 None |
| DEV-11 | 重签名检测 | A | `isAPPResigned:` 传入空数组/任意 Team ID 返回 BOOL 且不崩溃；传入当前 Team ID 列表时返回 `false` |
| DEV-12 | Reachability 状态一致性 | A | `sharedInstance.reachable == (reachabilityStatus != NotReachable)`；`reachabilityStatusString` 非空 |
| DEV-13 | Reachability 多观察者 | M | 页面注册观察者 A、B；切换飞行模式/Wi-Fi 后 A、B 均收到回调；移除 A 后 B 仍收到回调，A 不再收到 |
| DEV-14 | IP 地址格式 | A | `ipAddress:YES` 与 `ipAddress:NO` 为空或为合法 IPv4/IPv6 字符串（不抛异常） |
| DEV-15 | 网络状态文案 | A | `reachabilityStatusString` 非空；`reachableViaWiFi` 与 `reachableViaWWAN` 不同时为真 |

### A.2 界面（10）

| 编号 | 用例 | 类型 | 判定摘要 |
| --- | --- | --- | --- |
| UI-01 | Loading HUD 显示 | A | `showLoadingHUD` 后 300ms 内主窗口存在 HUD 视图（按库实现查找添加的 HUD 容器/类） |
| UI-02 | Loading HUD 隐藏 | A | `hideLoading` 后 500ms 内 HUD 视图从窗口移除；`hideAllLoading` 同样生效 |
| UI-03 | Loading 全类型不崩溃 | A | 遍历库支持的全部 `JGSHUDType` 依次显示并隐藏，各等待 100ms，无异常且最终无残留 HUD |
| UI-04 | Toast 自动消失 | A | 1s 时长 Toast 显示后存在，1.5s 内自动移除 |
| UI-05 | Toast 自定义与指定视图 | M | 自定义文案/样式/位置生效；在指定容器展示时不覆盖全屏，容器外区域可正常交互 |
| UI-06 | Alert 各样式与回调 | M | 普通提示、确认框、带输入框、ActionSheet（iPad popover 锚点正确）均可正常弹出/关闭，回调记录与点击一致 |
| UI-07 | 字符串扩展输出 | A | 内置 5 组输入（截取、包含、前后缀、替换、去空白）返回值与预期完全一致；空串/emoji 不崩溃 |
| UI-08 | URL 解析与拼接 | A | 内置合法 URL 的 scheme/host/path/query 解析结果与预期一致；拼接参数后 URL 字符串一致；非法 URL 返回 nil 不崩溃 |
| UI-09 | 颜色构造 | A | `#2563EB` 解析后 R/G/B 分量等于 37/99/235（±1）；带 Alpha 的 Hex 解析正确；非法 Hex 返回 nil |
| UI-10 | 图片扩展输出 | A | 内置示例图缩放至 120×120 后尺寸精确；圆角/圆形裁剪输出非空且尺寸不变；JPEG/PNG 编码结果非空 |

### A.3 安全（17）

| 编号 | 用例 | 类型 | 判定摘要 |
| --- | --- | --- | --- |
| SEC-01 | AES-128 字符串往返 | A | 固定明文、16 字节密钥、16 字节 IV：加密后 ≠ 明文，解密后 == 明文 |
| SEC-02 | AES-256 字符串往返 | A | 固定明文、32 字节密钥、16 字节 IV：同理往返一致 |
| SEC-03 | AES-128 Data 往返 | A | 固定 UTF-8 Data 加密再解密，字节完全一致 |
| SEC-04 | AES-256 Data 往返 | A | 固定二进制 Data（含 0x00、0xFF）往返字节一致 |
| SEC-05 | AES 错误密钥与空 IV | A | 错误密钥解密结果 ≠ 正确明文（为空或乱码）；空 IV 调用不崩溃且往返行为与库文档一致 |
| SEC-06 | AES 文件往返 | A | 临时文件内容经加解密写回后与原文一致；完成后临时文件已清理 |
| SEC-07 | RSA 加解密往返 | A | 内置演示密钥：短明文（≤ 100 字节）公钥加密 → 私钥解密 == 原文；空输入返回 nil 不崩溃 |
| SEC-08 | RSA 签名与验签 | A | 原文签名验签通过；篡改原文/签名后验签失败 |
| SEC-09 | SHA-256 向量校验 | A | 固定文本摘要等于内置标准向量；沙盒文件摘要等于对 `Data` 计算的 SHA-256 |
| SEC-10 | Base64 往返与向量 | A | 字符串→Base64→字符串往返一致；固定向量编码结果一致；空输入处理与库一致 |
| SEC-11 | 安全键盘类型切换 | M | 字母/符号/数字/身份证键盘可切换；系统键盘不弹出；输入正常上屏 |
| SEC-12 | 安全键盘配置项 | M | 大小写、全半角符号、数字随机/非随机、随机键盘、点击高亮开关立即生效 |
| SEC-13 | 安全键盘防复制粘贴 | M | 长按输入框无选择/粘贴菜单；不可剪切/复制；输入内容不进入系统剪贴板 |
| SEC-14 | 安全键盘输入加密存储 | A | 开启逐字符加密时，键盘输入缓冲区不含连续明文（通过库提供的加密方法/可观察接口断言）；关闭后恢复正常 |
| SEC-15 | 当前安装包完整性校验 | A | `checkAPPResourcesHash:` 回调中 `unpassFiles` 与 `unpassPlistInfo` 均为空 |
| SEC-16 | 完整性校验异常检出 | A | 单测环境构造被修改的资源与 `Info.plist` 副本，校验结果能列出对应异常项（不修改生产包） |
| SEC-17 | 完整性校验黑白名单 | A | 单测中分别配置文件名/扩展名/目录黑名单与子目录白名单，`shareInstance` 属性读回与设置一致 |

### A.4 基础（16）

| 编号 | 用例 | 类型 | 判定摘要 |
| --- | --- | --- | --- |
| BASE-01 | Keychain 存取往返 | A | 测试 Key 写入后读取 == 写入值；删除后读取为空 |
| BASE-02 | Keychain 覆盖保存 | A | 同 Key 连续写入 v1、v2，读取为 v2 |
| BASE-03 | Keychain 不存在 Key | A | 读取随机 Key 返回 nil，不崩溃 |
| BASE-04 | UserDefaults 读写删 | A | `JGSUserDefaults` 测试键写入→读取→删除，三步符合预期 |
| BASE-05 | UserDefaults 多类型 | A | String/Int/Double/Bool/Array/Dictionary/Data 七种类型写入读取一致 |
| BASE-06 | JSON 基础类型转换 | A | 内置 JSON 转模型：Int/Double/Bool/String/URL/集合/可选字段全部正确 |
| BASE-07 | JSON 桥接类型转换 | A | NSString/NSNumber/NSArray/NSDictionary 桥接模型转换结果与预期一致 |
| BASE-08 | JSON 自定义类型转换 | A | 枚举（RawRepresentable）、自定义 `JGSTransformable` 模型转换正确；`jg_plainValue()` 回转一致 |
| BASE-09 | JSON 非法输入健壮性 | A | 非 `{`/`[` 开头字符串、类型不匹配、缺字段、`null` 输入均返回 nil 或默认值，不崩溃 |
| BASE-10 | 集合安全取值 | A | 内置 NSArray/NSDictionary 样例的类型取值、越界/错误类型返回 nil，与预期一致 |
| BASE-11 | Data 扩展 | A | Hex 与 Data 互转一致；Data SHA-256 与标准向量一致；Base64 扩展往返一致 |
| BASE-12 | Date 扩展 | A | 固定时间戳格式化字符串与预期一致；解析还原时间戳一致 |
| BASE-13 | Set/Number 扩展 | A | NSSet/Set 成员判断与转换正确；NSNumber 类型转换结果符合预期 |
| BASE-14 | 日志配置生效 | A | 关闭日志后缓冲不新增；级别过滤只保留 ≥ 配置级别；超长日志按截断/截断方式处理，缓冲内容符合配置 |
| BASE-15 | 文件工具 | A | 测试目录内创建/写入/读取/追加/存在/大小/列表/删除结果全部符合预期；完成后目录清理 |
| BASE-16 | 方法交换 | A | 测试专用类的两个方法经 `JGSRuntimeSwizzledMethod` 交换后调用结果互换；再次交换恢复 |

### A.5 布局与适配（9，XCUITest）

| 编号 | 用例 | 类型 | 判定摘要 |
| --- | --- | --- | --- |
| ADP-01 | 单栏 push 隐藏 TabBar | U | 紧凑宽度：列表点击进入详情，出现返回按钮；进入次级页后 TabBar 隐藏；返回一级页后 TabBar 恢复 |
| ADP-02 | 50/50 等分 | U | 常规宽度：左列与右列宽度差 ≤ 1pt；两列等高；分割线居中 |
| ADP-03 | 顶部导航栏模式切换 | U | 默认：分屏仅一条导航栏，宽度 == 容器宽度；关闭「顶部通栏导航」后：左右各一条独立导航栏（各占 50%、顶部对齐），左标题 = Tab 名、右标题 = 当前页名，外部通栏栏隐藏；二级页返回后恢复；关闭「次级页全屏切换」（仅右列 push）时：右列自身导航栏隐藏，下一级页标题/右侧按钮/返回按钮（`nav.right.back.<tab>`）镜像到通栏导航栏或右列独立导航栏，点击返回只 pop 右列栈 |
| ADP-04 | 底部 TabBar 通栏/左列切换 | U | 默认：TabBar 位于底部、宽度 == 窗口宽度，分屏任意页面可见；关闭「底部通栏 TabBar」后：宽度 == 左列宽度且仅一级页可见，进入全屏二级页隐藏、返回恢复；仅右列 push 不改变一级页状态（通栏保持可见，仅左列模式下仍仅在左列底部可见、宽度 == 左列宽度）；始终无侧边栏与顶部标签栏 |
| ADP-05 | 形态切换状态保持 | U | 分屏选中某页 → 单栏（旋转或窗口缩放）→ 回到分屏，选中页与输入内容保持；单栏详情 → 分屏后右列展示同页；iPhone Duo 展开竖屏关闭「iPhone Duo 竖屏左右分屏」→ 单栏（左列列表全宽、右列详情消失、TabBar 全宽且仅一级页可见），开启 → 恢复 50/50 分屏；旋转横屏恒为 50/50 分屏（不受该开关影响） |
| ADP-06 | 外屏导航栏贴顶 | U | iPhone Duo 折叠态：导航栏 frame.minY == 0（无顶部空隙）；返回后正常 |
| ADP-07 | 窄窗口降级单栏 | U | iPad 窗口宽度 < 600pt 或紧凑宽度时切换为单栏，一级页 TabBar 可见，进入次级页隐藏 |
| ADP-08 | 滚动不收起导航栏与 TabBar | U | 导航栏滚动不隐藏/缩小；可见的 TabBar 不随滚动最小化或收起；按可见性规则展示 |
| ADP-09 | 深色模式可用 | U | 切换深色模式后页面不空白、文字/背景对比清晰；TabBar 与导航栏背景符合主题；不产生布局错位 |

> 新增行为（iPhone Duo 竖屏单栏/分屏切换、分屏右列独立 push 与左列点击重置 Root、仅开关持久化且非开关点击状态重启不恢复）由 UI 自动化扩展用例 `testDuoPortraitSplitToggle`、`testRightPaneSecondaryPushAndLeftReset`、`testNonSwitchClickStateNotPersistedAcrossRelaunch` 覆盖；ADP 用例数量保持 9 条、总用例数量保持 67 条。`testNonSwitchClickStateNotPersistedAcrossRelaunch` 覆盖：切换安全 Tab 选中 S02、在 V04 修改外观分段（深色）与日志模式/级别/截断分段并关闭「iPhone Duo 竖屏左右分屏」开关后退出，再次不带参数启动，断言 TabBar 回到设备 Tab 且仅设备 Tab 选中、设备列表默认选中 D01 并展示 D01、安全 Tab 回到 S01（非 S02）、V04 外观/日志模式/级别/截断回到默认分段且非修改后分段、`v04.switch.duoPortraitSplit` 保持关闭（"0"）；用例开始以 `-JGSBaseLabResetState` 清理磁盘状态，结束清理标准 UserDefaults；该扩展用例不计入 ADP 用例数。

---

## 附录 B：报告 JSON Schema（schemaVersion = 1）

```json
{
  "schemaVersion": 1,
  "reportId": "3F2504E0-4F89-11D3-9A0C-0305E82C3301",
  "generatedAt": "2026-12-16T21:30:00+08:00",
  "status": "completed",
  "app": {
    "name": "JGSBase Lab",
    "version": "1.4.7",
    "build": "20261226.0027",
    "bundleId": "com.meijigao.JGSourceBaseLab-Pod"
  },
  "library": {
    "name": "JGSourceBase",
    "version": "1.4.7",
    "build": "20261225"
  },
  "environment": {
    "deviceModel": "iPhone Duo",
    "machineIdentifier": "iPhone19,4",
    "systemName": "iOS",
    "systemVersion": "27.1",
    "isSimulator": false,
    "isFoldable": true,
    "posture": "ExpandedLandscape",
    "locale": "zh-Hans",
    "theme": "dark"
  },
  "summary": {
    "total": 67,
    "passed": 63,
    "failed": 1,
    "skipped": 2,
    "pendingManual": 1,
    "passRate": 0.984,
    "totalDurationMs": 3200
  },
  "groups": [
    {
      "id": "device",
      "title": "设备",
      "total": 15,
      "passed": 14,
      "failed": 0,
      "skipped": 0,
      "pendingManual": 1,
      "results": [
        {
          "caseId": "DEV-01",
          "title": "设备标识完整",
          "type": "automated",
          "status": "passed",
          "startedAt": "2026-12-16T21:29:58+08:00",
          "durationMs": 3,
          "message": "deviceMachineIdentifier=iPhone19,4",
          "actual": "iPhone19,4 / iPhone19,4",
          "manualNote": null
        }
      ]
    }
  ]
}
```

**字段约束**：`status` 取 `completed` / `cancelled`；`passRate` 分母为 `total - skipped - pendingManual`（为 0 时记 0）；`type` 取 `automated` / `uiTest` / `manual`；`results` 按附录 A 编号升序；`actual` 与 `message` 单条 ≤ 2048 字符且不得包含密钥、完整明文。

---

## 附录 C：文档使用说明（给 AI 编码的约束）

1. 以本 PRD 为唯一需求来源；实现时优先保证第 4 章适配规范、第 5 章页面验收、第 6 章用例模型、附录 A 用例编号的准确性，不得自行改动用例 ID、Tab 数量、页面结构。
2. 遇到 API 名称不确定时（例如 Toast 方法签名、安全键盘配置属性、日志方法参数），直接读取 `JGSourceBase` 对应头文件/README 确认，不臆造接口；若库能力与本文描述不一致，以库头文件为准并在实现注释中说明。
3. 所有新增 UI 文案必须同时补齐 `zh-Hans` 与 `en` 两份本地化；颜色只能引用 `JGSTheme` Token。
4. 每完成一个功能页，必须同时补齐该页 `pageID` 对应的用例实现（或标记手动）并在验证中心可见；不得先交页面后补用例。
5. 适配相关代码（分屏、导航栏、TabBar、姿态监听）必须有对应注释引用第 4 章条款号，便于回归审查。
