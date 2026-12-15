//
//  JGSDemoViewController.h
//  JGSourceBaseDemo
//
//  Created by 梅继高 on 2021/9/15.
//  Copyright © 2021 MeiJiGao. All rights reserved.
//

#import <UIKit/UIKit.h>
#import "JGSDemoTableData.h"
#import <Masonry/Masonry.h>

NS_ASSUME_NONNULL_BEGIN

#define JGSDemoShowConsoleLog(vcT, fmt, ...) { \
    JGSLog(fmt, ## __VA_ARGS__); \
    if ([vcT isKindOfClass:JGSDemoViewController.class]) { \
        [vcT showConsoleLog:(@"%s Line: %@\n" fmt ""), __PRETTY_FUNCTION__, @(__LINE__), ## __VA_ARGS__]; \
    } \
}

FOUNDATION_EXTERN NSDictionary<NSAttributedStringKey, id> *JGSDemoTitleTextAttributes(void);
FOUNDATION_EXTERN NSDictionary<NSAttributedStringKey, id> *JGSDemoSubTitleTextAttributes(void);

@interface JGSDemoViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, copy, nullable) NSString *title; // 标题
@property (nonatomic, copy, nullable) NSString *subTitle; // 副标题，用于设置多行标题

@property (nonatomic, strong, readonly) UITableView *tableView; // 测试项列表，tableSectionData控制显示隐藏
@property (nonatomic, strong, readonly) UIScrollView *scrollView; // 默认隐藏，页面内容较多是使用该容器，默认隐藏，需要手动设置hidden控制显示
@property (nonatomic, strong, readonly) UITextView *textView; // 是否显示Table底部调试输出的文本框，默认显示

@property (nonatomic, copy) NSArray<JGSDemoTableSectionData *> *tableSectionData;

/// 分屏模式（折叠设备展开态横屏）下，列表页功能页面需要展示到的右侧详情导航栈
/// 单栏模式下为 nil，功能页面按原有逻辑 push 到当前导航栈
@property (nonatomic, weak, nullable) UINavigationController *jg_detailNavigationController;

- (instancetype)initWithCoder:(NSCoder *)aDecoder NS_UNAVAILABLE;
- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;

- (void)showConsoleLog:(NSString *)format, ...;

/// 页面跳转统一入口：分屏模式推入右侧详情导航栈，单栏模式推入当前导航栈
- (void)jg_pushViewController:(UIViewController *)viewController;
- (void)jg_pushViewController:(UIViewController *)viewController animated:(BOOL)animated;

@end

@interface JGSDemoNavigationController : UINavigationController

@end

NS_ASSUME_NONNULL_END
