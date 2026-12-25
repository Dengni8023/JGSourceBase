//
//  JGSBaseUtils.m
//  JGSourceBase
//
//  Created by 梅继高 on 2022/2/10.
//  Copyright © 2022 MeiJiGao. All rights reserved.
//

#import "JGSBaseUtils.h"
#import <objc/runtime.h>
#import "JGSBase+Private.h"

void JGSInnerRuntimeSwizzledMethod(Class cls, SEL originSelector, SEL swizzledSelector, BOOL classMethod) {
    
    // 获取原始方法和新方法
    Method originMethod = class_getInstanceMethod(cls, originSelector);
    Method swizzledMethod = class_getInstanceMethod(cls, swizzledSelector);

    // 如果是类方法，则获取类方法并使用元类
    if (classMethod) {
        originMethod = class_getClassMethod(cls, originSelector);
        swizzledMethod = class_getClassMethod(cls, swizzledSelector);
        // 类方法必须使用 MetaClass
        if (!class_isMetaClass(cls)) {
            cls = objc_getMetaClass(NSStringFromClass(cls).UTF8String);
        }
    } else {
        // 实例方法必须使用 Class
        if (class_isMetaClass(cls)) {
            cls = objc_getClass(NSStringFromClass(cls).UTF8String);
        }
    }

    // 如果原始方法或新方法为空，则直接返回
    if (originMethod == nil || swizzledMethod == nil) {
        return;
    }
    
    /*
     严谨的方法替换逻辑：
     1. 检查运行时源方法的实现是否已执行
     2. 将新的实现添加到源方法，用来做检查用，避免源方法没有实现（有实现，但运行时尚未执行到该方法的实现）
     3. 如果源方法已有实现，会返回 NO，此时直接交换源方法与新方法的实现即可
     4. 如果源方法尚未实现，会返回 YES，此时新的实现已替换原方法的实现，需要将源方法的实现替换到新方法
     
     对于部分代理方法，可能存在该类本身是没有进行实现的，此时将新的实现添加到源方法必返回YES
     之后不需要在进行其他操作，在新的实现内部如需执行源方法，需要判断新方法与源方法实现是否一致，一致时则不能执行原方法(否则死循环)
     */
    BOOL didAddMethod = class_addMethod(cls, originSelector, method_getImplementation(swizzledMethod), method_getTypeEncoding(swizzledMethod));
    if (didAddMethod) {
        class_replaceMethod(cls, swizzledSelector, method_getImplementation(originMethod), method_getTypeEncoding(originMethod));
    }
    else {
        method_exchangeImplementations(originMethod, swizzledMethod);
    }
}

FOUNDATION_EXTERN void JGSRuntimeSwizzledMethod(Class cls, SEL originSelector, SEL swizzledSelector) {
    // 调用内部方法进行方法交换，参数为类、原始方法选择器、新方法选择器，且指定为实例方法
    JGSInnerRuntimeSwizzledMethod(cls, originSelector, swizzledSelector, NO);
}

FOUNDATION_EXTERN void JGSRuntimeSwizzledClassMethod(Class cls, SEL originSelector, SEL swizzledSelector) {
    // 调用内部方法进行方法交换，参数为类、原始方法选择器、新方法选择器，且指定为类方法
    JGSInnerRuntimeSwizzledMethod(cls, originSelector, swizzledSelector, YES);
}

@implementation JGSBaseUtils

+ (NSBundle *)classBundle {
    
    static NSBundle *bundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        bundle = [NSBundle bundleForClass:[self class]] ?: [NSBundle mainBundle];
    });
    return bundle;
}

+ (NSBundle *)resourceBundle {
    
    static NSBundle *bundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        
        // bundle 可能位于：Framework 根目录（XCFramework/Framework 内嵌）、主工程根目录（Pod/静态库复制）、SPM 资源包
        NSArray<NSString *> *bundleNames = @[
            JGSourceBaseResourceBundleName,
            @"JGSourceBase_JGSourceBase.bundle",
        ];
        NSMutableArray<NSString *> *basePaths = @[].mutableCopy;
        NSBundle *classBundle = [self classBundle];
        if (classBundle.resourcePath.length > 0) {
            [basePaths addObject:classBundle.resourcePath];
        }
        if (classBundle.bundlePath.length > 0) {
            [basePaths addObject:classBundle.bundlePath];
        }
        NSBundle *mainBundle = [NSBundle mainBundle];
        if (mainBundle.resourcePath.length > 0) {
            [basePaths addObject:mainBundle.resourcePath];
        }
        if (mainBundle.bundlePath.length > 0) {
            [basePaths addObject:mainBundle.bundlePath];
        }
        
        NSFileManager *fileManager = [NSFileManager defaultManager];
        for (NSString *basePath in basePaths) {
            for (NSString *bundleName in bundleNames) {
                NSString *path = [basePath stringByAppendingPathComponent:bundleName];
                if ([fileManager fileExistsAtPath:path]) {
                    bundle = [NSBundle bundleWithPath:path];
                    if (bundle) {
                        return;
                    }
                }
            }
        }
        
        // 兜底：通过 mainBundle 资源查找
        for (NSString *bundleName in bundleNames) {
            NSString *path = [mainBundle pathForResource:bundleName ofType:nil];
            if (path.length > 0) {
                bundle = [NSBundle bundleWithPath:path];
                if (bundle) {
                    return;
                }
            }
        }
    });
    return bundle;
}

+ (NSString *)pathInResourceBundle:(NSString *)resourceFile {
    
    if (resourceFile.length == 0) {
        return nil;
    }
    
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSBundle *bundle = [self resourceBundle];
    if (bundle) {
        NSString *path = [bundle pathForResource:resourceFile ofType:nil];
        if (path.length > 0 && [fileManager fileExistsAtPath:path]) {
            return path;
        }
        if (bundle.resourcePath.length > 0) {
            path = [bundle.resourcePath stringByAppendingPathComponent:resourceFile];
            if ([fileManager fileExistsAtPath:path]) {
                return path;
            }
        }
    }
    
    // 旧路径兜底：源码直接引用、Pod 资源直接拷贝等场景
    NSString *relativePath = [self fileInResourceBundle:resourceFile];
    if (relativePath.length > 0) {
        NSBundle *mainBundle = [NSBundle mainBundle];
        NSString *path = [mainBundle pathForResource:relativePath ofType:nil];
        if (path.length > 0 && [fileManager fileExistsAtPath:path]) {
            return path;
        }
        if (mainBundle.resourcePath.length > 0) {
            path = [mainBundle.resourcePath stringByAppendingPathComponent:relativePath];
            if ([fileManager fileExistsAtPath:path]) {
                return path;
            }
        }
    }
    
    return nil;
}

+ (NSString *)fileInResourceBundle:(NSString *)resourceFile {
    
    static NSString *bundleDir = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // 源码直接引用、打包方式引用 bundle 路径
        bundleDir = JGSourceBaseResourceBundleName;
        if ([[NSBundle mainBundle] pathForResource:bundleDir ofType:nil].length > 0) {
            JGSPrivateLog(@"%@ exist in main bundle", JGSourceBaseResourceBundleName);
            return;
        }
        
        // Pod等方式引用 bundle 路径
        bundleDir = [JGSourceBaseFrameworkBundleName stringByAppendingPathComponent:JGSourceBaseResourceBundleName];
        if ([[self classBundle] pathForResource:JGSourceBaseResourceBundleName ofType:nil].length > 0) {
            JGSPrivateLog(@"%@ exist in %@", JGSourceBaseResourceBundleName, JGSourceBaseFrameworkBundleName);
            return;
        }
        
        // bundle 不存在情况
        JGSPrivateLog(@"%@ not exist", JGSourceBaseResourceBundleName);
        bundleDir = nil;
    });
    
    NSString *name = bundleDir ? [bundleDir stringByAppendingPathComponent:resourceFile] : resourceFile;
    return name;
}

+ (UIImage *)imageInResourceBundle:(NSString *)name {
    
    UIImage *image = nil;
    NSBundle *bundle = [self resourceBundle];
    if (bundle && name.length > 0) {
        image = [UIImage imageNamed:name inBundle:bundle compatibleWithTraitCollection:nil];
    }
    if (!image) {
        image = [UIImage imageNamed:[self fileInResourceBundle:name]];
    }
    
    // tint color 渲染图片，可能导致图片未按照原图展示
    image = [image imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
    
    return image;
}

+ (NSString *)version {
    
    NSBundle *bundle = [NSBundle bundleForClass:self];
    NSString *version = [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    version = version.length > 0 ? version : @"1.0.0";
    NSString *build = [bundle objectForInfoDictionaryKey:@"CFBundleVersion"];
    build = build.length > 0 ? build : @"1";
    NSString *sourceVersion = [NSString stringWithFormat:@"JGSourceBase_V%@.%@", version, build];
    
    return sourceVersion;
}

@end

#pragma mark - 多场景、折叠设备兼容
UIWindow * _Nullable JGSKeyWindow(void) {
    
    UIApplication *app = [UIApplication sharedApplication];
    
    // 1. 前台 Scene：Active 优先，其次 Inactive
    // 折叠设备折叠/展开、多场景切换时，当前场景可能短暂处于 inactive 状态，一并纳入查找
    NSMutableArray<UIWindowScene *> *windowScenes = [NSMutableArray array];
    for (UIScene *scene in app.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            [windowScenes addObject:(UIWindowScene *)scene];
        }
    }
    
    NSMutableArray<UIWindowScene *> *foregroundScenes = [NSMutableArray array];
    for (UIWindowScene *windowScene in windowScenes) {
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            [foregroundScenes addObject:windowScene];
        }
    }
    for (UIWindowScene *windowScene in windowScenes) {
        if (windowScene.activationState == UISceneActivationStateForegroundInactive) {
            [foregroundScenes addObject:windowScene];
        }
    }
    
    // 2. 前台 Scene 中可见的 key window（含系统弹窗、键盘输入窗；多场景下需遍历全部前台 Scene）
    for (UIWindowScene *windowScene in foregroundScenes) {
        for (UIWindow *window in windowScene.windows) {
            if (window.isKeyWindow && !window.isHidden) {
                return window;
            }
        }
    }
    
    // 3. 前台 Scene 下可见的 normal 层窗口（排除键盘、系统弹窗等）
    for (UIWindowScene *windowScene in foregroundScenes) {
        for (UIWindow *window in windowScene.windows) {
            if (window.windowLevel == UIWindowLevelNormal && !window.isHidden) {
                return window;
            }
        }
    }
    
    // 4. 所有 Scene 中任意可见的 key window（Scene 处于后台/过渡态时兜底）
    for (UIWindowScene *windowScene in windowScenes) {
        for (UIWindow *window in windowScene.windows) {
            if (window.isKeyWindow && !window.isHidden) {
                return window;
            }
        }
    }
    
    // 5. 所有 Scene 中任意可见的 normal 层窗口
    for (UIWindowScene *windowScene in windowScenes) {
        for (UIWindow *window in windowScene.windows) {
            if (window.windowLevel == UIWindowLevelNormal && !window.isHidden) {
                return window;
            }
        }
    }
    
    // 6. 兼容未接入 UIScene 生命周期的工程（AppDelegate.window）
    UIWindow *delegateWindow = app.delegate.window;
    if (delegateWindow && !delegateWindow.isHidden) {
        return delegateWindow;
    }
    
    // 走到这里说明 App 当前没有任何可用窗口，属于异常状态
    return nil;
}

// 无可用窗口时的屏幕兜底：优先取已连接场景的屏幕，折叠设备存在内外屏，避免直接使用 mainScreen
static UIScreen * _Nullable JGSFallbackScreen(void) {
    
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            return ((UIWindowScene *)scene).screen;
        }
    }
    
    UIScreen *screen = nil;
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0
    // iOS 26 起 UIScreen.mainScreen 已废弃，仅作为未接入 UIScene 的旧工程兜底
    JGSSuppressWarning_DeprecatedDeclarations({
        screen = [UIScreen mainScreen];
    });
#else
    screen = [UIScreen mainScreen];
#endif
    return screen;
}

CGFloat JGSDisplayScale(void) {
    
    UIWindow *window = JGSKeyWindow();
    if (window) {
        return window.windowScene.screen.scale ?: window.screen.scale;
    }
    
    CGFloat scale = JGSFallbackScreen().scale;
    return scale > 0 ? scale : 1.f;
}

CGSize JGSWindowSize(void) {
    
    UIWindow *window = JGSKeyWindow();
    if (window) {
        return window.bounds.size;
    }
    
    return JGSFallbackScreen().bounds.size;
}

UIInterfaceOrientation JGSInterfaceOrientation(void) {
    UIWindowScene *windowScene = JGSKeyWindow().windowScene;
    if (windowScene) {
        // iOS 26 起 windowScene.interfaceOrientation 已废弃，优先通过 effectiveGeometry 获取（iOS 16+）
#if __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_16_0
        if (@available(iOS 16.0, *)) {
            return windowScene.effectiveGeometry.interfaceOrientation;
        }
#endif
        JGSSuppressWarning_DeprecatedDeclarations({
            return windowScene.interfaceOrientation;
        });
    }
    
    // 无窗口场景时，以竖屏为默认方向（折叠设备折叠态及直板机默认均为竖屏）
    return UIInterfaceOrientationPortrait;
}

BOOL JGSInterfaceOrientationIsPortrait(void) {
    return UIInterfaceOrientationIsPortrait(JGSInterfaceOrientation());
}

BOOL JGSInterfaceOrientationIsLandscape(void) {
    return UIInterfaceOrientationIsLandscape(JGSInterfaceOrientation());
}
