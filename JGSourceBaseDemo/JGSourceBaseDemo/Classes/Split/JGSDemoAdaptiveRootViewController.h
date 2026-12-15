//
//  JGSDemoAdaptiveRootViewController.h
//  JGSourceBaseDemo
//
//  设备形态自适应根容器
//  - 折叠态（外屏）、展开态竖屏、普通直板机：使用单栏导航，即普通直板机 UI
//  - 折叠设备展开态横屏：使用 UISplitViewController 左右分屏，左侧功能列表、右侧详情
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface JGSDemoAdaptiveRootViewController : UIViewController

/// 单栏模式导航控制器（普通直板机 UI）
@property (nonatomic, strong, readonly) UINavigationController *singleColumnNavigationController;
/// 分屏模式容器，惰性创建
@property (nonatomic, strong, readonly, nullable) UISplitViewController *splitViewController;
/// 当前是否处于分屏布局
@property (nonatomic, assign, readonly, getter=isSplitLayoutActive) BOOL splitLayoutActive;

/// 分屏导航栏样式开关，修改后立即生效并持久化
/// - YES（默认）：顶部一条横跨左右两列的通栏导航栏，两列自身导航栏隐藏
/// - NO：左右两列分别展示各自导航控制器的导航栏
@property (nonatomic, assign) BOOL usesUnifiedNavigationBar;

/// 列表页工厂
/// 单栏与分屏两种布局各自持有独立的列表页实例，避免同一控制器被重复添加为子控制器
- (instancetype)initWithListViewControllerFactory:(UIViewController * (^ _Nullable)(void))factory NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

/// 根据当前设备姿态、窗口尺寸重新选择布局
- (void)refreshLayoutAnimated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
