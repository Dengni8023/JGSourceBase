//
//  JGSKeyboardConstants.m
//  JGSourceBase
//
//  Created by 梅继高 on 2022/2/10.
//  Copyright © 2022 MeiJiGao. All rights reserved.
//

#import "JGSKeyboardConstants.h"
#import "JGSCategory+UIColor.h"
#import "JGSBaseUtils.h"

FOUNDATION_EXTERN UIColor * const JGSKeyboardToolBarColor(void) {
    return JGSColorRGB(253, 253, 253); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardToolBarTitleColor(void) {
    return [UIColor lightGrayColor];
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardToolBarItemTitleColor(void) {
    return JGSColorRGB(66, 66, 66); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardToolBarItemSelectedTitleColor(void) {
    return JGSColorRGB(68, 121, 251); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardBackgroundColor(void) {
    return JGSColorRGB(209, 213, 217); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardKeyInputColor(void) {
    return JGSColorRGB(255, 255, 255); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardKeyFuncColor(void) {
    return JGSColorRGB(173, 178, 188); // 系统键盘截图取色
}

FOUNDATION_EXTERN UIColor * const JGSKeyboardKeyTitleColor(void) {
    return JGSColorRGB(0, 0, 0);// 系统键盘截图取色
}

FOUNDATION_EXTERN UIFont * const JGSKeyboardToolBarTitleFont(void) {
    return [UIFont systemFontOfSize:16];
}

FOUNDATION_EXTERN UIFont * const JGSKeyboardToolBarItemTitleFont(void) {
    return [UIFont boldSystemFontOfSize:16];
}

FOUNDATION_EXTERN UIFont * const JGSKeyboardKeyInputTitleFont(void) {
    return [UIFont systemFontOfSize:20];
}

FOUNDATION_EXTERN UIFont * const JGSKeyboardKeyFuncTitleFont(void) {
    return [UIFont systemFontOfSize:16];
}

CGFloat const JGSKeyboardHighlightedColorAlpha = 0.6;
CGFloat const JGSKeyboardToolbarHeight = 44.f;

/// 当前键盘宽度下的布局设备类别：iPad 分屏/侧拉等窄窗口（宽度小于 500pt）使用紧凑参数
static NSString *JGSKeyboardLayoutDeviceKey(CGFloat keyboardWidth) {
    
    if ([UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad &&
        keyboardWidth >= 500.f) {
        return @"iPad";
    }
    return @"iPhone";
}

/// 推荐键盘输入区域高度（不含顶部工具条与底部安全区）
/// 说明：
/// - 紧凑设备（iPhone 及 iPad 窄窗口）：竖屏随键盘宽度在 200~236pt 递增，横屏固定 162pt，保证按键高度 33~48pt
/// - iPad 常规窗口：竖屏 240~330pt，横屏 260~360pt，避免大屏横向按键高度无限放大
static CGFloat JGSKeyboardRecommendedHeight(CGFloat keyboardWidth, BOOL isPortrait) {
    
    NSString *deviceKey = JGSKeyboardLayoutDeviceKey(keyboardWidth);
    if ([deviceKey isEqualToString:@"iPad"]) {
        if (isPortrait) {
            CGFloat height = keyboardWidth * 0.34f;
            return round(MIN(MAX(height, 240.f), 330.f));
        }
        CGFloat height = keyboardWidth * 0.29f;
        return round(MIN(MAX(height, 260.f), 360.f));
    }
    
    if (isPortrait) {
        CGFloat clampedWidth = MIN(MAX(keyboardWidth, 320.f), 440.f);
        CGFloat height = 216.f + (clampedWidth - 375.f) * 0.28f;
        return round(MIN(MAX(height, 200.f), 236.f));
    }
    return 162.f;
}

NSInteger const JGSKeyboardLinesNumber = 4;
NSInteger const JGSKeyboardMaxItemsInLine = 10;
NSInteger const JGSKeyboardNumberItemsInLine = 3;

NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *JGSKeyboardInterItemSpacing(void) {
    
    static NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *spacingInfo = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        spacingInfo = @{
            @"iPad": @{
                    @"Portrait": @(12.f),
                    @"Landscape": @(16.f),
            },
            @"iPhone": @{
                    @"Portrait": @(4.f),
                    @"Landscape": @(8.f),
            }
        };
    });
    
    return spacingInfo;
};

NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *JGSKeyboardLineSpacing(void) {
    
    static NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *spacingInfo = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        spacingInfo = @{
            @"iPad": @{
                    @"Portrait": @(9.f),
                    @"Landscape": @(12.f),
            },
            @"iPhone": @{
                    @"Portrait": @(8.f),
                    @"Landscape": @(6.f),
            }
        };
    });
    
    return spacingInfo;
}

NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *JGSKeyboardKeyWHRatio(void) {
    
    static NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *whRatioInfo = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        whRatioInfo = @{
            @"iPad": @{
                    @"Portrait": @(60.f / 55.f),
                    @"Landscape": @(85.f / 75.f),
            },
            @"iPhone": @{
                    @"Portrait": @(3.f / 4.f),
                    @"Landscape": @(32.f / 15.f),
            }
        };
    });
    
    return whRatioInfo;
}

CGFloat const JGSKeyboardKeyInterSpacing(void) {
    
    BOOL isPortrait = JGSInterfaceOrientationIsPortrait();
    NSString *orientation = isPortrait ? @"Portrait" : @"Landscape";
    NSString *device = JGSKeyboardLayoutDeviceKey(JGSWindowSize().width);
    
    NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *spacingInfo = JGSKeyboardInterItemSpacing();
    NSNumber *spacing = spacingInfo[device][orientation];
    
    return [spacing floatValue];
};

CGFloat const JGSKeyboardKeyLineSpacing(void) {
    
    BOOL isPortrait = JGSInterfaceOrientationIsPortrait();
    NSString *orientation = isPortrait ? @"Portrait" : @"Landscape";
    NSString *device = JGSKeyboardLayoutDeviceKey(JGSWindowSize().width);
    
    NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *spacingInfo = JGSKeyboardLineSpacing();
    NSNumber *spacing = spacingInfo[device][orientation];
    
    return [spacing floatValue];
}

CGFloat const JGSKeyboardKeyWidthHeightRatio(void) {
    
    BOOL isPortrait = JGSInterfaceOrientationIsPortrait();
    NSString *orientation = isPortrait ? @"Portrait" : @"Landscape";
    NSString *device = JGSKeyboardLayoutDeviceKey(JGSWindowSize().width);
    
    NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *whRatioInfo = JGSKeyboardKeyWHRatio();
    NSNumber *ratio = whRatioInfo[device][orientation];
    
    return [ratio floatValue];
}

NSDictionary *JGSKeyboardSizeInfo(void) {
    
    // 折叠设备折叠/展开、分屏、旋转后窗口尺寸与安全区均会变化，此处不做缓存，每次按当前窗口实时计算
    UIWindow *window = JGSKeyWindow();
    UIEdgeInsets safeAreaInsets = window.safeAreaInsets;
    CGSize screenSize = window.bounds.size;
    if (screenSize.width <= 0 || screenSize.height <= 0) {
        screenSize = JGSWindowSize();
    }
    if (screenSize.width <= 0 || screenSize.height <= 0) {
        screenSize = CGSizeMake(375, 667); // 无窗口场景兜底尺寸
    }
    
    BOOL isPortrait = JGSInterfaceOrientationIsPortrait();
    CGFloat shortSide = MIN(screenSize.width, screenSize.height);
    CGFloat longSide = MAX(screenSize.width, screenSize.height);
    
    // 竖屏键盘宽度取窗口短边；横屏键盘宽度取长边并扣除左右安全区
    CGFloat protraitWidth = MAX(shortSide - (isPortrait ? safeAreaInsets.left + safeAreaInsets.right : 0), 0);
    CGFloat landscapeWidth = longSide;
    if (isPortrait) {
        // 刘海/灵动岛等机型的竖屏顶部安全区与横屏左右安全区基本一致，先按此估算；旋转后按实际安全区重算
        if (safeAreaInsets.top >= 44.f) {
            landscapeWidth -= safeAreaInsets.top * 2.f;
        }
    }
    else {
        landscapeWidth -= (safeAreaInsets.left + safeAreaInsets.right);
    }
    landscapeWidth = MAX(landscapeWidth, 0);
    
    NSDictionary<NSString *, NSNumber *> *keyboardWidthInfo = @{
        @"Portrait": @(protraitWidth),
        @"Landscape": @(landscapeWidth)
    };
    
    NSMutableDictionary<NSString *, NSString *> *sizeInfo = @{}.mutableCopy;
    [keyboardWidthInfo enumerateKeysAndObjectsUsingBlock:^(NSString * _Nonnull key, NSNumber * _Nonnull obj, BOOL * _Nonnull stop) {
        
        BOOL portrait = [key isEqualToString:@"Portrait"];
        CGFloat keyboardWidth = obj.floatValue;
        // 键盘高度按设备类别、横竖方向与当前可用宽度推荐取值，按键大小随键盘高度与宽度自适应
        CGFloat keyboardHeight = JGSKeyboardRecommendedHeight(keyboardWidth, portrait);
        CGSize size = CGSizeMake(keyboardWidth, keyboardHeight);
        sizeInfo[key] = NSStringFromCGSize(size);
    }];
    
    return sizeInfo;
}

NSString * const JGSKeyboardTitleLetters = @"Abc";
NSString * const JGSKeyboardTitleSymbolWithNumber = @".?123";
NSString * const JGSKeyboardTitleSymbols = @"#+=";
NSString * const JGSKeyboardTitleNumbers = @"123";
NSString * const JGSKeyboardTitleIDCard = @"身份证";
FOUNDATION_EXTERN NSString * const JGSKeyboardTitleForType(JGSKeyboardType type) {
    
    //JGSKeyboardTypeLetter = 0, // 英文字母键盘
    //JGSKeyboardTypeSymbol, // 符号键盘
    //JGSKeyboardTypeNumber, // 数字键盘
    NSArray *titles = @[JGSKeyboardTitleLetters, JGSKeyboardTitleSymbols, JGSKeyboardTitleNumbers, JGSKeyboardTitleIDCard];
    NSInteger typeIdx = type - JGSKeyboardTypeLetter;
    if (typeIdx >= 0 && typeIdx < titles.count) {
        return titles[typeIdx];
    }
    return titles.firstObject;
}

FOUNDATION_EXTERN NSArray<NSString *> * const JGSKeyboardKeysForType(JGSKeyboardType type, BOOL fullAngle, BOOL symbolWithNum) {
    
    switch (type) {
        case JGSKeyboardTypeLetter:
            return @[
                @"q", @"w", @"e", @"r", @"t", @"y", @"u", @"i", @"o", @"p",
                @"a", @"s", @"d", @"f", @"g", @"h", @"j", @"k", @"l",
                @"z", @"x", @"c", @"v", @"b", @"n", @"m",
            ];
            break;
            
        case JGSKeyboardTypeSymbol:
            if (fullAngle) {
                
                if (symbolWithNum) {
                    return @[
                        @"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9", @"0",
                        // 系统键盘按键，系统输入 UIKeyboardTypeNumbersAndPunctuation 类型时切换到中文输入时获取
                        // 中文左、右引号差别较小，肉眼容易当成一个符号
                        // 电脑键盘输入中文单、双引号为同一按键，自动配对识别成左、右引号
                        @"-", @"/", @"：", @"；", @"（", @"）", @"¥", @"@", @"“", @"”",
                        @"。", @"，", @"、", @"？", @"！", @".",
                    ];
                }
                else {
                    return @[
                        // 系统键盘按键，系统输入 UIKeyboardTypeNumbersAndPunctuation 类型时切换到中文输入时获取
                        // 系统键盘获取缺失右单引号，因此删除最后一行第三个字符 "^_^" ，行末增加右单引号 "’"
                        // 中文左、右引号差别较小，肉眼容易当成一个符号
                        // 电脑键盘输入中文单、双引号为同一按键，自动配对识别成左、右引号
                        @"【", @"】", @"｛", @"｝", @"#", @"%", @"^", @"*", @"+", @"=",
                        @"_", @"—", @"\\", @"｜", @"～", @"《", @"》", @"$", @"&", @"·",
                        @"…", @"，", /*@"^_^", */@"？", @"！", @"‘", @"’",
                    ];
                }
            } else {
                
                if (symbolWithNum) {
                    return @[
                        @"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9", @"0",
                        // 系统键盘按键，系统输入 UIKeyboardTypeASCIICapable 键盘类型时获取
                        @"-", @"/", @":", @";", @"(", @")", @"$", @"&", @"@", @"\"",
                        @".", @",", @"?", @"!", @"'",
                    ];
                }
                else {
                    return @[
                        // 系统键盘按键，系统输入 UIKeyboardTypeASCIICapable 键盘类型时获取
                        @"[", @"]", @"{", @"}", @"#", @"%", @"^", @"*", @"+", @"=",
                        @"_", @"\\", @"|", @"~", @"<", @">", @"€", @"£", @"¥", @"•",
                        @".", @",", @"?", @"!", @"'",
                    ];
                }
            }
            break;
            
        case JGSKeyboardTypeNumber: {
            // 数字输入：小数点"."
            return @[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9", @"0", @"."];
        }
            break;
            
        case JGSKeyboardTypeIDCard: {
            // 身份证输入：校验位x
            return @[@"1", @"2", @"3", @"4", @"5", @"6", @"7", @"8", @"9", @"0", @"x"];
        }
            break;
    }
}

FOUNDATION_EXTERN NSString * const JGSKeyboardReturnTitleForType(UIReturnKeyType type) {
    
    switch (type) {
        case UIReturnKeyDone:
            return @"完成";
            break;
            
        case UIReturnKeyNext:
            return @"下一项";
            break;
            
        default:
            return @"完成";
            break;
    }
}

@implementation JGSKeyboardConstants

#pragma mark - End

@end
