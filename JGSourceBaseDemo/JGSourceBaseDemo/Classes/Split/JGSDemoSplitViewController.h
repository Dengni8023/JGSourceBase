//
//  JGSDemoSplitViewController.h
//  JGSourceBaseDemo
//
//  折叠设备（iPhone Duo）展开态横屏使用的左右分屏容器
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface JGSDemoSplitViewController : UISplitViewController

/// 左右分屏
/// @param primaryViewController 左侧列表（通常为导航控制器）
/// @param secondaryViewController 右侧详情（通常为导航控制器）
- (instancetype)initWithPrimaryViewController:(UIViewController *)primaryViewController
                       secondaryViewController:(UIViewController *)secondaryViewController NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithStyle:(UISplitViewControllerStyle)style NS_UNAVAILABLE;
- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
