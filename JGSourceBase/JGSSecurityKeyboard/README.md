<!--
 * @Author: 梅继高
 * @Date: 2021-12-07 21:07:27
 * @LastEditTime: 2026-12-13 22:10:00
 * @LastEditors: Dengni8023
 * @Description: 
 * @FilePath: /JGSourceBase/JGSourceBase/JGSSecurityKeyboard/README.md
 * Copyright © 2021 MeiJigao. All rights reserved.
-->
# `JGSourceBase`自定义安全键盘

`JGSSecurityKeyboard`使用手册及方案介绍

[TOC]

## 1. 快速使用

`iOS` 自定义安全键盘需要将输入框的 `inputView` 属性设置为 `JGSSecurityKeyboard` 实例，一般在输入框初始化时指定。

```objc
#import <JGSourceBase/JGSourceBase.h>

JGSSecurityKeyboard *keyboard = [JGSSecurityKeyboard keyboardWithTextInput:textField title:@"请输入登录密码"];
// 键盘属性配置（可选，均有默认值）
keyboard.aesEncryptInputCharByChar = YES; // 输入内容逐字符 AES 加密后存入内存，默认 NO（整体加密）
keyboard.randomPad = NO;                  // 字母/符号键盘是否随机布局，默认 NO
keyboard.randomNumPad = YES;              // 数字键盘是否随机布局，默认 YES
keyboard.enableFullAngle = NO;            // 是否支持全角符号输入，默认 NO
textField.inputView = keyboard;

// 获取原始输入内容（secureTextEntry 时 textField.text 返回 "•" 掩码）
NSString *originText = textField.jg_securityOriginText;
```

键盘类型及创建方式：

| 键盘类型 | 创建方法 | 说明 |
| --- | --- | --- |
| 通用（字母 + 符号） | `+ keyboardWithTextInput:title:` / `+ keyboardWithTextField:title:` | 支持字母、符号（可与数字混合）键盘切换，`title` 非空时顶部显示 `JGSKeyboardToolbar` |
| 数字 | `+ numberKeyboardWithTextInput:title:` | 仅数字 `0-9`，支持随机布局 |
| 身份证 | `+ idCardKeyboardWithTextInput:title:` | 数字 `0-9` 与 `X`，用于中国居民身份证号输入 |

> ⚠️ 建议在 `AppDelegate` 中禁止第三方键盘，避免输入内容不受控：
>
> ```objc
> - (BOOL)application:(UIApplication *)application
> shouldAllowExtensionPointIdentifier:(UIApplicationExtensionPointIdentifier)extensionPointIdentifier {
>     // 返回 NO 表示禁止该扩展点；com.apple.keyboard-service 为第三方键盘扩展点，禁止后仅可使用系统键盘
>     if ([extensionPointIdentifier isEqualToString:@"com.apple.keyboard-service"]) {
>         return NO;
>     }
>     return YES;
> }
> ```

多个输入框共用键盘时，建议每个输入框使用独立实例（键盘持有 `textInput` 弱引用，并在 `layoutSubviews` 中按输入框 `inputView` 类型刷新布局）。

## 2. `JGSourceBase`自定义安全键盘设计

```mermaid
flowchart LR
	subgraph UseSafeKeyboard[使用自定义安全软件盘]
		start(UITextInput协议输入组件<br/>初始化) --设置inputView--> 安全软件盘{JGSSecurityKeyboard} --inputView = JGSSecurityKeyboard安全软件盘实例--> stop(完成安全软件盘配置)

		subgraph 安全软件盘
			CheckSwitch -->|数字输入0-9.| numer[JGSSecurityKeyboard<br/>+numberKeyboardWithTextField:title:] --> inputView[JGSSecurityKeyboard实例] --> keyboardPrperties[键盘属性配置]
			CheckSwitch -->|中国居民身份证输入0-9X| idNo[JGSSecurityKeyboard<br/>+idCardKeyboardWithTextField:title:] --> inputView
			CheckSwitch -->|通用安全输入| common[JGSSecurityKeyboard<br/>+keyboardWithTextField:title:] --> inputView

			keyboardPrperties --> aesEncryptInputCharByChar[是否使用AES逐字符加密<br/>默认关闭<br/>关闭时整体内容AES加密]
			keyboardPrperties --> randomPad[是否开启非数字键盘随机顺序<br/>默认关闭]
			keyboardPrperties --> randomNumPad[是否开启数字键盘随机顺序<br/>默认开启]
			keyboardPrperties --> enableFullAngle[是否开启全角符号输入<br/>默认关闭]
			keyboardPrperties --> enableHighlightedWhenTap[是否允许非录屏时点击高亮<br/默认开启>]
			
		end
	end
```

键盘随机布局流程：

```mermaid
flowchart LR
	subgraph SafeKeyboardInit[安全软件盘随机布局]
		start(键盘初始化) --> 键盘按键[keyboardKeys] --> 键位排序+分组[sortKeys] --> addKeys[按键位添加按键] --> drawKeys[drawRect<br/>绘制展示图形内容的功能按钮] --> stop(完成随机布局)

		subgraph 键盘按键
			boardType{键盘类型} -->|英文字符键盘| charKeys[a-z] --> boardKeys[键盘输入按键]
			boardType{键盘类型} -->|数字输入<br/>中国居民身份证输入| numKeys[0-9] --> boardKeys
			boardType{键盘类型} -->|符号键盘| fullAngle{全半角} --是--> fullWithNum{是否混合数字} --是--> fullNumSym[数字+部分全角符号] --> boardKeys

			fullWithNum --否--> fullSym[全角符号] --> boardKeys
			fullAngle --否--> halfWithNum{是否混合数字} --是--> halfNumSym[数字+部分半角符号] --> boardKeys

			halfWithNum --否--> halfSym[半角符号] --> boardKeys
		end
		subgraph 键位排序+分组
			sortKeys{键盘类型} -->|数字输入<br/>中国居民身份证输入<br/>0-9| 数字键盘随机排序确定键位[randomNumKeys] --> numGroup[10个按键按<br/>3+3+3+1分四组] --> addNumSym[第四组第一个<br/>位置添加符号./X]
			
			subgraph 数字键盘随机排序确定键位
				randomNumPad{键盘属性} -->|是| randomNumKeys[键位随机排序] --> sortNumKeys[数字键位]
				randomNumPad -->|否| keepNumKeys[键位不变]--> sortNumKeys
			end

			sortKeys -->|英文字符输入<br/>a-z| 通用键盘随机排序确定键位[randomLetterKeys] --> letterGroup[26个按键按<br/>10+9+7分三组]
			
			subgraph 通用键盘随机排序确定键位
				letterRandomPad{键盘属性randomPad} -->|是| randomLetterKeys[键位随机排序] --> sortLetterKeys[通用键盘键位]
				letterRandomPad -->|否| keepLetterKeys[键位不变]--> sortLetterKeys
			end

			sortKeys -->|半角数字<br/>符号输入| 半角数字+符号随机排序确定键位[randomHalfNumSymKeys] --> halfNumSymGroup[按键按<br/>非随机数字+10+5分三组]
			subgraph 半角数字+符号随机排序确定键位
				halfNumSymRandomPad{键盘属性randomPad} -->|是| randomHalfNumSymKeys[键位随机排序] --> sortHalfNumSymKeys[通用键盘键位]
				halfNumSymRandomPad -->|否| keepHalfNumSymKeys[键位不变]--> sortHalfNumSymKeys
			end

		end
	end
	
```

按键事件处理流程：

```mermaid
flowchart LR
	subgraph SafeKeyboardInput[安全软件盘输入]
		input[用户输入] --> inputType{输入类型}
		
		inputType --> touch{点击} --> touchType{点击类型}
		inputType --> doubleClick{双击}
		inputType --> longPress{长按击}

		touchType --touchesBegan--> beginKeyType{按键类型}
		touchType --touchesMoved--> moveKeyType{按键类型}
		touchType --touchesEnded--> keyType{按键类型}
		touchType --touchesCancelled--> keyType{按键类型}

		beginKeyType --shift[大小写切换]--> refreshKeyboard[Shift按键背景色切换<br/>英文字母大小写刷新展示] --> stop
		moveKeyType --> moveInKey{点击位置是否在按键内} --是--> recordScreen[是否录屏] --是--> normalKey[按键还原]
		recordScreen --否--> enableHighlightedWhenTap{键盘属性enableHighlightedWhenTap} --是--> highlightKey[按键高亮]
		moveInKey{点击位置是否在按键内} --否--> normalKey
	end
```

键盘结构说明：

1. `JGSSecurityKeyboard` 内布局设计包含：
	- 顶部工具：`JGSKeyboardToolbar`
	
	- 键盘输入区域：
	
		- 字母、符号输入按键：英文字母、数字、全（中文）半（英文）角符号
	
		- 功能按键：键盘切换、符号切换、全半角切换、大小写切换、空格、删除、回车换行
		
		```
		按照键盘输入内容分别涉及的键盘输入区域：
		英文字母输入：JGSLetterKeyboard
		数字、中国居民身份证号输入：JGSNumberKeyboard
		全（中文）半（英文）角符号输入：JGSSymbolKeyboard
		```

	- 监听设备转屏切换，更新键盘布局（此时仅更新按键展示大小，键位不变）

2. 键盘输入安全设计：

	- `JGSKeyboardKey` 自定义按钮，继承自 `UILabel`，接受用户的点击（`Touch`）、长按（`LongPressGesture`）、双击（`TapGesture`）操作，实现用户输入。

	- 键盘非功能键位随机布局，对要展示的按键标题进行随机排序后，布局键盘输入按键。
	
	- 为节省图片资源占用空间，使用图形绘制方式绘制展示为图形的功能按键。
	
	- 所有按键事件经由 `[JGSBaseKeyboard keyboardKeyAction: event:]` 传递到 `[JGSSecurityKeyboard keyboardKeyAction: key: keyEvent:]` 进行内容输入、功能切换处理；针对内容输入，经 `[JGSSecurityKeyboard keyboardInputText:]` 传递到系统组件扩展的自定义方法 `[id<JGSSecurityKeyboardTextInput> jg_keyboardInputText:]` 进行输入内容处理。
	
	- `[id<JGSSecurityKeyboardTextInput> jg_keyboardInputText:]` 方法内部通过输入组件 `delegate` 的各方法判断是否允许输入用户的输入，允许时调用系统输入组件的 `[id<JGSSecurityKeyboardTextInput> setText:]` 方法进行后续处理。
	
	- 使用 `Method Swizzing` 方案，在用户输入时 `hook` 系统组件的 `setText:` 方法将用户输入内容存入自定义属性 `jg_securityOriginText`，同时对系统组件填充无意义字符 `•`；获取文本内容时 `hook` 系统组件的 `text` 方法返回填充的无意义字符。

	```
	- (void)JGSSwizzing_setText:(NSString *)text {
    
		self.jg_securityOriginText = text;
		if ([self.inputView isKindOfClass:[JGSSecurityKeyboard class]] && self.isSecureTextEntry) {
			// 掩码显示 "•"
			NSString *dotSecStr = @"";
			for (NSInteger i = 0; i < text.length; i++) {
				dotSecStr = [dotSecStr stringByAppendingString:JGSSecurityKeyboardSecChar];
			}
			text = dotSecStr;
		}
		[self JGSSwizzing_setText:text];
	}

	- (NSString *)JGSSwizzing_text {
		
		// textField.text 不能直接返回输入原始值，原始值通过 textField.jg_securityOriginText 获取，避免调试 hook 系统接口抓取输入原始值
		//if ([self.inputView isKindOfClass:[JGSSecurityKeyboard class]]) {
		//    return self.jg_securityOriginText;
		//}
		return [self JGSSwizzing_text];
	}
	```
	
	- 系统输入组件自定义属性 `jg_securityOriginText`，在 `set` 方法中进行输入内容的加密、内存记录存储；在 `get` 方法中对内存记录内容解密、返回给外部。

	```
	- (void)setJg_securityOriginText:(NSString *)jg_securityOriginText {
		
		if (![self.inputView isKindOfClass:[JGSSecurityKeyboard class]]) {
			return;
		}
		
		JGSSecurityKeyboard *securityKeyboard = (JGSSecurityKeyboard *)self.inputView;
		if (!securityKeyboard.aesEncryptInputCharByChar) {
			NSString *secText = [securityKeyboard aesOperation:kCCEncrypt text:jg_securityOriginText];
			objc_setAssociatedObject(self, &kJGSSecurityKeyboardTextInputOriginTextKey, secText, OBJC_ASSOCIATION_COPY_NONATOMIC);
			return;
		}
		
		NSMutableArray<NSString *> *secText = @[].mutableCopy;
		for (NSInteger i = 0; i < jg_securityOriginText.length; i++) {
			NSString *charText = [jg_securityOriginText substringWithRange:NSMakeRange(i, 1)];
			[secText addObject:[securityKeyboard aesOperation:kCCEncrypt text:charText]];
		}
		objc_setAssociatedObject(self, &kJGSSecurityKeyboardTextInputOriginTextKey, secText.copy, OBJC_ASSOCIATION_COPY_NONATOMIC);
	}

	- (NSString *)jg_securityOriginText {
		
		if (![self.inputView isKindOfClass:[JGSSecurityKeyboard class]]) {
			return self.text;
		}
		
		JGSSecurityKeyboard *securityKeyboard = (JGSSecurityKeyboard *)self.inputView;
		if (!securityKeyboard.aesEncryptInputCharByChar) {
			
			NSString *secText = objc_getAssociatedObject(self, &kJGSSecurityKeyboardTextInputOriginTextKey);
			return [securityKeyboard aesOperation:kCCDecrypt text:secText];
		}
		
		NSArray<NSString *> *secText = objc_getAssociatedObject(self, &kJGSSecurityKeyboardTextInputOriginTextKey);
		NSMutableString *jg_securityOriginText = @"".mutableCopy;
		for (NSString *obj in secText) {
			[jg_securityOriginText appendString:[securityKeyboard aesOperation:kCCDecrypt text:obj]];
		}
		
		return jg_securityOriginText.copy;
	}
	```

## 3. 键盘布局设计思路

1. 根据设备（`iPhone`/`iPad`）、窗口可用宽度、横竖屏方向计算推荐键盘高度，按键宽高在键盘输入区域 `layoutSubviews` 中按当前可用宽高与间距重新计算（见 3.4）。
2. 根据设备的 `safeArea`、设备宽、键盘高，实时计算键盘输入区域的大小，不做单例缓存。
3. 键盘输入区域根据键盘显示区域大小、按键行、列展示情况计算每个按钮的布局。
4. 每个按钮 `JGSKeyboardKey` 继承 `UILabel` 实现点击、长按、双击操作处理。
5. 应用旋转、折叠/展开时更新键盘高度，对应键盘输入区域变化，按键重新布局。
6. 键盘整体为自动布局，处理 `SafeArea` 边距等问题；键盘输入区域使用非自动布局，仅需要处理输入区域内部的布局计算处理。

### 3.1 键盘转屏高度修改

应用转屏时键盘布局适配关键在于键盘高度修改，键盘宽度系统自动根据屏幕宽度重新布局（键盘内部元素布局需开发处理）

1. 自定义键盘初始化时必须指定大于0的高度，否则后续键盘不会展示，更新高度也不会生效。
2. 键盘转屏需要监听系统通知进行键盘高度更新，可监听的通知包括：
	
		1、UIKeyboardWillChangeFrameNotification
		2、UIKeyboardDidChangeFrameNotification
		3、UIKeyboardWillShowNotification
		4、UIApplicationDidChangeStatusBarOrientationNotification（iOS 13 起多场景下已废弃，不再可靠）

应用方向变化等导致键盘大小变化处理，需要考虑通知接收频率、及性能问题：

> 仅监听 `UIKeyboardWillChangeFrameNotification` 即可实现修改键盘高度操作
> 
> 通知执行顺序大概（键盘高度不实际更新是存在差异情况）如下：
> 
>  1、UIApplicationDidChangeStatusBarOrientationNotification：应用转屏后执行一次，最先执行
> 
> 2、UIKeyboardWillChangeFrameNotification：键盘弹出、应用转屏均会执行，如果收到通知不进行键盘高度更新，则仅执行一次，每更新一次则会重复执行一次
> 
> 3、UIKeyboardDidChangeFrameNotification：与 keyboardWillChangeFrame 配对执行，如果收到通知不进行键盘高度更新，则仅执行一次，每更新一次则会重复执行两次
> 
> 4、UIKeyboardWillShowNotification：键盘弹出、应用转屏均会执行，如果收到通知不进行键盘高度更新，则仅执行一次，每更新一次则会重复执行一次
	    
经测试：

> 1、在键盘高度不实际更新（调用更新方法，但是键盘实际高度不变）的情况下 UIKeyboardWillShowNotification 执行顺序在 UIKeyboardDidChangeFrameNotification 之后
> 
> 2、其他情况 UIKeyboardWillShowNotification、UIKeyboardDidChangeFrameNotification 执行顺序和高度更新的时机存在关联，可自行测试

收到 `UIKeyboardWillChangeFrameNotification`、 `UIKeyboardWillShowNotification`、 `UIKeyboardDidChangeFrameNotification` 时：
 
> 1、需要判断当前输入框是否有焦点，多个输入框同时存在时，系统通知可能多次发送
> 
> 2、每个通知处理方法均可执行键盘高度更新，UIKeyboardDidChangeFrameNotification 更新则会重复更新键盘高度，不建议在此处更新
> 
> 3、UIKeyboardWillShowNotification 通知中更新高度，则需要待转屏动画执行结束后键盘高度更新才会执行
> 
> <font color="red">综上，键盘高度更新在 UIKeyboardWillChangeFrameNotification 中进行最合适</font>
	    

`UIKeyboardWillShowNotification` 中更新高度注意：

<font color="red">

转屏时 `UIKeyboardWillChangeFrameNotification` 通知首次执行在 `UIKeyboardDidChangeFrameNotification` 通知之后

如仅在 `UIKeyboardWillShowNotification` 更新键盘高度，键盘转屏动画完成之后才会执行键盘高度更新操作，键盘高度变化不流畅

</font>

### 3.2 键盘输入区域键盘、按键布局刷新

由于键盘整体自动布局，键盘高度变化后，键盘输入区域 `frame` 会发生变化，根据键盘输入区域的整体大小、普通按钮的宽高比、功能按钮（键盘切换、符号切换、全半角切换、大小写切换、空格、删除、回车换行）宽度与普通按钮按照一定比例处理，计算各按钮的 `frame`。

1. 初始化时大概计算一次各按钮的布局。
2. 在键盘展示时、转屏等情况，在键盘的 `layoutSubviews` 方法中重新计算、更新键盘布局。

### 3.3 折叠设备与多场景适配（`iOS 27`）

自 `1.4.7` 起，键盘模块不再依赖 `UIScreen.mainScreen`、`statusBarOrientation` 等在多场景（`UIScene`）、折叠设备下不准确的 `API`：

1. 键盘宽度取 `JGSWindowSize().width`，键盘尺寸计算使用 `JGSKeyWindow()` 所在窗口的 `safeAreaInsets`，应用分屏、多窗口时与当前窗口一致
2. 横竖屏判断使用 `JGSInterfaceOrientation()`（取当前窗口场景的方向），替代 `statusBarOrientation`
3. 键盘高度相关常量不再单例缓存，折叠/展开、转屏后按需重新计算
4. 录屏状态判断：`iOS 17` 起使用 `UITraitCollection.sceneCaptureState`，低版本回退到 `UIScreen.isCaptured`，录屏时禁用按键点击高亮

折叠设备（`iPhone Duo`）展开态横屏进入左右分屏时，键盘仅覆盖其所属窗口，高度按窗口宽度重新计算；折叠/展开、旋转均会触发 `UIKeyboardWillChangeFrameNotification`，键盘按上述规则自动更新高度，业务侧无需额外处理。

### 3.4 全设备横竖屏尺寸适配

#### 工具条高度

`JGSKeyboardToolbarHeight` 固定为 `44pt`（常量），横竖屏一致；`JGSKeyboardToolbar` 初始化约束与键盘整体高度计算统一使用该常量。

`iOS 26+` 下 `JGSKeyboardToolbarItem` 通过 `@available(iOS 26, *)` 设置 `hidesSharedBackground = YES`，隐藏系统新设计对工具条按钮的共享背景气泡效果，使工具条保持固定 `44pt` 高度展示。

#### 键盘推荐高度与按键尺寸

`JGSKeyboardSizeInfo()` 按当前窗口短边/长边、安全区与界面方向实时计算横竖屏键盘内容高度（不含顶部工具条与底部安全区）：

| 设备 / 窗口形态 | 竖屏内容高度 | 横屏内容高度 |
| --- | --- | --- |
| `iPhone` 及 `iPad` 窄窗口（可用宽度 `< 500pt`） | `200~236pt`，按宽度 `320~440pt` 线性递增（`375pt` 宽为 `216pt`） | `162pt` |
| `iPad` 常规窗口（可用宽度 `>= 500pt`） | `240~330pt`（宽度 × `0.34` 后限幅） | `260~360pt`（宽度 × `0.29` 后限幅） |

- 按键行高由推荐高度扣减行间距后在 `layoutSubviews` 中均分，按键列宽由键盘可用宽度扣减列间距后按单行最多按键数均分，边距与按键间距一致；大屏设备不再因宽度过大导致按键无限增高。
- `iPad` 分屏/侧拉窗口宽度 `< 500pt` 时自动切换为紧凑间距与紧凑高度，避免按 `iPad` 常规参数计算导致按键过小或过高。
- 横屏宽度扣除左右安全区；竖屏初始化时若顶部安全区存在，按顶部安全区估算横屏左右安全区，转屏后按实际值重新计算。

#### 转屏、折叠/展开自适应

1. 监听 `UIKeyboardWillChangeFrameNotification`，按当前方向、窗口安全区与工具条高度更新键盘高度约束（无高度约束的旧场景按 `frame` 兜底）。
2. `JGSSecurityKeyboard` 在 `layoutSubviews` 中兜底检查并按当前方向与窗口安全区修正高度约束，覆盖转屏通知早于方向更新、折叠/展开、分屏尺寸变化等场景。
3. 子键盘（字母、符号、数字、身份证）在各自 `layoutSubviews` 中按最新键盘宽高重新计算按键 `frame`，同时随横竖屏切换间距；业务侧无需处理旋转刷新。

## 4. `JGSourceBase`自定义安全键盘类说明

1. `JGSBaseKeyboard`：键盘输入区域键盘的父类
2. `JGSKeyboardConstants`：键盘布局、样式定义常量
3. `JGSKeyboardToolbar`：键盘顶部工具条，在键盘有标题时显示
4. `JGSLetterKeyboard`：英文字母输入键盘
5. `JGSNumberKeyboard`：数字输入键盘，支持身份证号输入键盘
6. `JGSSecurityKeyboard`：安全键盘入口文件
7. `JGSSymbolKeyboard`：符号输入键盘
8. `UITextInput+JGSSecurityKeyboard`：输入组件扩展，定义 `JGSSecurityKeyboardTextInput` 协议（`jg_securityOriginText`、`jg_keyboardInputText:` 等），并为 `UITextField`、`UITextView` 提供默认实现

## 5. 键盘效果图（`iPhone XS`）

<table>
<tr>
<td><img src="http://github-blog.dengni8023.com/iOS自定义安全键盘JGSourceBase解读-1.png"/></td>
<td><img src="http://github-blog.dengni8023.com/iOS自定义安全键盘JGSourceBase解读-2.png"/></td>
<td><img src="http://github-blog.dengni8023.com/iOS自定义安全键盘JGSourceBase解读-3.png"/></td>
</tr>
</table>

![](http://github-blog.dengni8023.com/iOS自定义安全键盘JGSourceBase解读-4.png)

# 参考资料

1. [SecurityKeyboard设计思路解读](http://dengni8023.top/2021/12/04/iOS自定义安全键盘JGSourceBase解读)
