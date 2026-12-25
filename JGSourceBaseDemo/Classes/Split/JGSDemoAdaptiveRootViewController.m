//
//  JGSDemoAdaptiveRootViewController.m
//  JGSourceBaseDemo
//

#import "JGSDemoAdaptiveRootViewController.h"
#import "JGSDemoSplitViewController.h"
#import "JGSDemoDetailViewController.h"
#import "JGSDemoViewController.h"
@import JGSourceBase;

// 非折叠设备调试分屏效果开关，可通过启动参数 -JGSForceSplitLayout YES 开启
static NSString * const JGSForceSplitLayoutKey = @"JGSForceSplitLayout";

// 分屏导航栏样式开关的持久化键，默认统一通栏
static NSString * const JGSDemoUnifiedSplitNavigationBarKey = @"JGSDemoUnifiedSplitNavigationBar";

// 通栏导航栏标准高度，与普通直板机导航栏保持一致
static CGFloat const JGSDemoUnifiedNavigationBarHeight = 44.f;

@interface JGSDemoAdaptiveRootViewController () <UINavigationControllerDelegate>

@property (nonatomic, copy, nullable) UIViewController * (^listViewControllerFactory)(void);
@property (nonatomic, strong) UINavigationController *singleColumnNavigationController;
@property (nonatomic, strong, nullable) UISplitViewController *splitViewController;
@property (nonatomic, assign) BOOL splitLayoutActive;

// 分屏模式下横跨左右两列的统一导航栏
@property (nonatomic, strong) UIView *unifiedBarContainer;
@property (nonatomic, strong) UINavigationBar *unifiedNavigationBar;
@property (nonatomic, strong, nullable) UINavigationItem *unifiedNavigationItem;

// 单栏模式下补齐顶部状态栏区域的背景色：折叠设备外屏的状态栏为悬浮样式，
// 导航栏未延伸到屏幕顶端会露出一条白边，与普通直板机表现不一致
@property (nonatomic, strong) UIView *singleColumnStatusBarBackdrop;

@end

@implementation JGSDemoAdaptiveRootViewController

#pragma mark - Life Cycle
- (instancetype)initWithListViewControllerFactory:(UIViewController * (^ _Nullable)(void))factory {
    
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _listViewControllerFactory = [factory copy];
        _splitLayoutActive = NO;
        
        NSNumber *unifiedNavigationBar = [[NSUserDefaults standardUserDefaults] objectForKey:JGSDemoUnifiedSplitNavigationBarKey];
        _usesUnifiedNavigationBar = unifiedNavigationBar ? unifiedNavigationBar.boolValue : YES;
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    self.view.backgroundColor = [UIColor colorWithWhite:0.96 alpha:1.f];
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    
    [self jg_installChildViewController:self.singleColumnNavigationController];
    // 置于最上层：仅填补导航栏上方的空隙，不覆盖导航栏本体（高度按导航栏实际位置计算）
    [self.view addSubview:self.singleColumnStatusBarBackdrop];
    [self refreshLayoutAnimated:NO];
    
    // 折叠/展开、旋转时系统通过该通知告知姿态变化
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(jg_postureDidChange:) name:JGSDevicePostureDidChangeNotification object:nil];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    
    [self jg_layoutSplitChrome];
    [self jg_layoutSingleColumnChrome];
    
    // 折叠设备折叠/展开时窗口尺寸由系统直接调整，不一定会走 viewWillTransitionToSize:
    // 布局过程中不直接增删子控制器，避免触发新的布局循环
    if ([self jg_shouldUseSplitLayout] != self.splitLayoutActive) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self refreshLayoutAnimated:YES];
        });
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    
    // 首屏页面导航栏配色在 viewWillAppear 之后才确定，此处再同步一次单栏顶部补齐区域
    [self jg_layoutSingleColumnChrome];
}

- (void)viewSafeAreaInsetsDidChange {
    [super viewSafeAreaInsetsDidChange];
    
    // 状态栏/刘海高度变化时通栏导航栏、单栏顶部背景随之调整
    [self jg_layoutSplitChrome];
    [self jg_layoutSingleColumnChrome];
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> _Nonnull context) {
        [self jg_layoutSplitChrome];
        [self jg_layoutSingleColumnChrome];
    } completion:^(id<UIViewControllerTransitionCoordinatorContext> _Nonnull context) {
        [self refreshLayoutAnimated:NO];
        [self jg_layoutSplitChrome];
        [self jg_layoutSingleColumnChrome];
    }];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    
    if (previousTraitCollection.horizontalSizeClass != self.traitCollection.horizontalSizeClass) {
        [self refreshLayoutAnimated:YES];
    }
}

- (void)jg_postureDidChange:(NSNotification *)noti {
    // 通知到达时窗口尺寸可能尚未更新，延迟到下一次主线程循环处理
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshLayoutAnimated:YES];
    });
}

#pragma mark - Split Navigation Bar Style
- (void)setUsesUnifiedNavigationBar:(BOOL)usesUnifiedNavigationBar {
    
    BOOL changed = (_usesUnifiedNavigationBar != usesUnifiedNavigationBar);
    _usesUnifiedNavigationBar = usesUnifiedNavigationBar;
    [[NSUserDefaults standardUserDefaults] setBool:usesUnifiedNavigationBar forKey:JGSDemoUnifiedSplitNavigationBarKey];
    
    if (changed) {
        [self jg_applySplitNavigationBarStyle];
    }
}

- (void)jg_applySplitNavigationBarStyle {
    
    // 单栏模式由导航控制器自带导航栏负责，配置在下次进入分屏时应用
    if (!self.splitLayoutActive) {
        return;
    }
    
    BOOL unified = self.usesUnifiedNavigationBar;
    
    // 通栏模式隐藏两列自身导航栏，分列模式恢复展示
    [self jg_setColumnsNavigationBarHidden:unified];
    
    if (unified) {
        [self jg_installSplitChrome];
    } else {
        [self jg_uninstallSplitChrome];
    }
    
    [self jg_layoutSplitChrome];
}

- (void)jg_setColumnsNavigationBarHidden:(BOOL)hidden {
    
    UINavigationController *primaryNavigation = [self.splitViewController viewControllerForColumn:UISplitViewControllerColumnPrimary];
    if ([primaryNavigation isKindOfClass:[UINavigationController class]]) {
        [primaryNavigation setNavigationBarHidden:hidden animated:NO];
    }
    
    UINavigationController *secondaryNavigation = [self.splitViewController viewControllerForColumn:UISplitViewControllerColumnSecondary];
    if ([secondaryNavigation isKindOfClass:[UINavigationController class]]) {
        [secondaryNavigation setNavigationBarHidden:hidden animated:NO];
    }
}

#pragma mark - Layout
- (void)refreshLayoutAnimated:(BOOL)animated {
    
    BOOL shouldSplit = [self jg_shouldUseSplitLayout];
    if (shouldSplit == self.splitLayoutActive) {
        return;
    }
    
    UIViewController *fromViewController = shouldSplit ? self.singleColumnNavigationController : self.splitViewController;
    UIViewController *toViewController = shouldSplit ? self.splitViewController : self.singleColumnNavigationController;
    if (toViewController.parentViewController == self) {
        self.splitLayoutActive = shouldSplit;
        return;
    }
    
    NSTimeInterval duration = animated ? 0.3 : 0;
    self.splitLayoutActive = shouldSplit;
    
    // 进入分屏时先装好通栏导航栏，退出分屏时等动画结束再移除，避免切换过程中顶部跳变
    if (shouldSplit) {
        [self jg_applySplitNavigationBarStyle];
    }
    
    if (duration > 0 && fromViewController.parentViewController == self) {
        
        // 交叉淡入淡出：新容器先以透明加入，动画结束后再移除旧容器
        // 不使用 transitionWithView:，避免铰链状态通知同时到达时快照动画被中断留下半透明残影
        toViewController.view.alpha = 0;
        [self jg_installChildViewController:toViewController];
        // 两列导航栏显示状态需在分屏容器视图加载后再设置，否则会被 UISplitViewController 内部重置
        [self jg_applySplitNavigationBarStyle];
        [UIView animateWithDuration:duration animations:^{
            toViewController.view.alpha = 1;
            fromViewController.view.alpha = 0;
        } completion:^(BOOL finished) {
            fromViewController.view.alpha = 1;
            [self jg_removeChildViewController:fromViewController];
            if (!shouldSplit) {
                [self jg_uninstallSplitChrome];
            }
            [self jg_layoutSplitChrome];
        }];
    } else {
        [self jg_removeChildViewController:fromViewController];
        [self jg_installChildViewController:toViewController];
        if (!shouldSplit) {
            [self jg_uninstallSplitChrome];
        }
        [self jg_applySplitNavigationBarStyle];
        [self jg_layoutSplitChrome];
        [self jg_layoutSingleColumnChrome];
    }
    
    JGSLog(@"Layout: %@, posture: %@, window: %@", shouldSplit ? @"Split" : @"Single", [JGSDevice postureString], NSStringFromCGSize(self.view.bounds.size));
}

- (BOOL)jg_shouldUseSplitLayout {
    
    CGSize size = self.view.bounds.size;
    if (size.width <= 0 || size.height <= 0) {
        return NO;
    }
    
    // 仅展开态横屏使用左右分屏，折叠态、展开态竖屏均为单栏
    if (size.width <= size.height) {
        return NO;
    }
    
    // 分屏仅在展开态启用：折叠设备外屏（铰链闭合）旋转为横屏时窗口同样宽大于高，
    // 但外屏仍应保持普通直板机 UI；铰链状态未知（如启动即处于展开态、尚未收到回调）时不阻断分屏
    if ([JGSDevice isFoldableDevice]) {
        if ([JGSDevice currentHingeStatus] == JGSDeviceHingeStatusClosed) {
            return NO;
        }
        return [JGSDevice currentPosture] == JGSDevicePostureExpandedLandscape;
    }
    
    // 直板机保持普通 UI；DEBUG 下可通过启动参数强制分屏，便于模拟器验证分屏效果
    return [[NSUserDefaults standardUserDefaults] boolForKey:JGSForceSplitLayoutKey];
}

#pragma mark - Split Chrome
- (void)jg_installSplitChrome {
    
    if (self.unifiedBarContainer.superview != self.view) {
        [self.view addSubview:self.unifiedBarContainer];
    }
    if (self.unifiedNavigationBar.superview != self.unifiedBarContainer) {
        [self.unifiedBarContainer addSubview:self.unifiedNavigationBar];
    }
    
    [self jg_syncUnifiedNavigationBar];
}

- (void)jg_uninstallSplitChrome {
    
    [self.unifiedBarContainer removeFromSuperview];
}

- (void)jg_layoutSplitChrome {
    
    // 单栏模式使用导航控制器自带的导航栏
    if (!self.splitLayoutActive) {
        return;
    }
    
    CGFloat width = CGRectGetWidth(self.view.bounds);
    CGFloat height = CGRectGetHeight(self.view.bounds);
    if (width <= 0 || height <= 0) {
        return;
    }
    
    // 分屏容器保持全屏铺满窗口：安全区由系统按列宽计算，直接下移会破坏右侧内容的安全区裁切
    self.splitViewController.view.frame = CGRectMake(0, 0, width, height);
    
    // 左右两列分别展示自身导航栏时，两列内容铺满整个窗口，无需额外避让
    if (!self.usesUnifiedNavigationBar) {
        self.splitViewController.additionalSafeAreaInsets = UIEdgeInsetsZero;
        return;
    }
    
    // 通栏导航栏：贴屏幕顶端，状态栏区域由容器背景色填充，导航栏本体保持标准高度
    CGFloat topInset = self.view.safeAreaInsets.top;
    CGFloat chromeHeight = topInset + JGSDemoUnifiedNavigationBarHeight;
    
    self.unifiedBarContainer.frame = CGRectMake(0, 0, width, chromeHeight);
    self.unifiedNavigationBar.frame = CGRectMake(0, topInset, width, JGSDemoUnifiedNavigationBarHeight);
    
    // 通过 additionalSafeAreaInsets 让两列内容避开顶部通栏导航栏，导航栏本身浮在最上层
    self.splitViewController.additionalSafeAreaInsets = UIEdgeInsetsMake(chromeHeight, 0, 0, 0);
    [self.view bringSubviewToFront:self.unifiedBarContainer];
}

#pragma mark - Single Column Chrome
- (void)jg_layoutSingleColumnChrome {
    
    // 分屏模式由通栏导航栏/两列自身导航栏负责，单栏顶部背景不参与
    if (self.splitLayoutActive) {
        self.singleColumnStatusBarBackdrop.hidden = YES;
        return;
    }
    
    CGFloat width = CGRectGetWidth(self.view.bounds);
    UINavigationBar *navigationBar = self.singleColumnNavigationController.navigationBar;
    if (width <= 0 || navigationBar.isHidden || navigationBar.window == nil || CGRectGetHeight(navigationBar.bounds) <= 0) {
        // 导航栏被页面隐藏、或尚未完成布局（高度为 0）时不补齐，避免顶部残留色条
        self.singleColumnStatusBarBackdrop.hidden = YES;
        return;
    }
    
    // 导航栏 frame 不含其背景向上延伸的部分：
    // - 直板机：导航栏顶部与状态栏底部重合（minY == safeArea.top），背景已延伸到屏幕顶端，无需补齐；
    // - 折叠设备外屏：状态栏为悬浮样式（safeArea.top 为 0），导航栏顶部仍在状态栏下方，
    //   二者差值即为背景未覆盖的空隙，用导航栏同色背景补齐，使其与普通直板机一致
    CGRect barRectInWindow = [navigationBar convertRect:navigationBar.bounds toView:nil];
    CGFloat topGap = CGRectGetMinY(barRectInWindow) - self.view.safeAreaInsets.top;
    if (topGap <= 0.5f) {
        self.singleColumnStatusBarBackdrop.hidden = YES;
        return;
    }
    
    self.singleColumnStatusBarBackdrop.hidden = NO;
    self.singleColumnStatusBarBackdrop.frame = [self.view convertRect:CGRectMake(0, 0, width, topGap) fromView:nil];
    self.singleColumnStatusBarBackdrop.backgroundColor = [self jg_singleColumnNavigationBarBackgroundColor];
    // 由分屏切回单栏时导航控制器视图会重新挂载到最上层，需保持一致置于顶部
    [self.view bringSubviewToFront:self.singleColumnStatusBarBackdrop];
}

/// 单栏导航栏当前背景色：导航栏配色随页面切换（Demo 随机主题色），顶部补齐区域需与其保持一致
- (UIColor *)jg_singleColumnNavigationBarBackgroundColor {
    
    UINavigationBar *navigationBar = self.singleColumnNavigationController.navigationBar;
    UIColor *color = navigationBar.standardAppearance.backgroundColor;
    if (!color) {
        color = navigationBar.scrollEdgeAppearance.backgroundColor;
    }
    if (!color) {
        color = navigationBar.compactAppearance.backgroundColor;
    }
    if (!color) {
        color = navigationBar.barTintColor;
    }
    
    // 补齐区域位于窗口白色背景之上，保留原 alpha 才能与导航栏自身的半透明背景观感一致
    return color ?: JGSDemoNavigationBarColor;
}

#pragma mark - Unified Navigation Bar
- (void)jg_configUnifiedNavigationBarAppearance {
    
    UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
    [appearance configureWithOpaqueBackground];
    appearance.backgroundColor = JGSDemoNavigationBarColor;
    appearance.backgroundEffect = nil;
    appearance.shadowColor = [UIColor clearColor];
    appearance.titleTextAttributes = JGSDemoTitleTextAttributes();
    
    UINavigationBar *navigationBar = self.unifiedNavigationBar;
    navigationBar.standardAppearance = appearance;
    navigationBar.scrollEdgeAppearance = appearance;
    navigationBar.compactAppearance = appearance;
    navigationBar.tintColor = [UIColor whiteColor];
    navigationBar.barTintColor = JGSDemoNavigationBarColor;
}

- (void)jg_syncUnifiedNavigationBar {
    
    // 仅通栏模式需要同步标题与按钮，分列模式各列导航栏自维护
    if (!self.splitLayoutActive || !self.usesUnifiedNavigationBar) {
        return;
    }
    
    UINavigationController *primaryNavigation = [self.splitViewController viewControllerForColumn:UISplitViewControllerColumnPrimary];
    UINavigationController *secondaryNavigation = [self.splitViewController viewControllerForColumn:UISplitViewControllerColumnSecondary];
    if (![primaryNavigation isKindOfClass:[UINavigationController class]] ||
        ![secondaryNavigation isKindOfClass:[UINavigationController class]]) {
        return;
    }
    
    // 右侧详情栈存在二级页面时，通栏导航栏展示详情页标题与返回按钮；
    // 否则展示左侧列表页标题与按钮，与普通直板机单条导航栏表现一致
    BOOL showsDetail = secondaryNavigation.viewControllers.count > 1;
    UINavigationController *sourceNavigation = showsDetail ? secondaryNavigation : primaryNavigation;
    UIViewController *topViewController = sourceNavigation.topViewController;
    if (!topViewController) {
        return;
    }
    
    UINavigationItem *sourceItem = topViewController.navigationItem;
    UINavigationItem *item = [[UINavigationItem alloc] initWithTitle:topViewController.title ?: @""];
    
    if (showsDetail) {
        if (sourceItem.leftBarButtonItems.count > 0) {
            item.leftBarButtonItems = [self jg_cloneBarButtonItems:sourceItem.leftBarButtonItems];
        } else {
            item.leftBarButtonItem = [self jg_backBarButtonItem];
        }
    } else if (sourceItem.leftBarButtonItems.count > 0) {
        item.leftBarButtonItems = [self jg_cloneBarButtonItems:sourceItem.leftBarButtonItems];
    }
    
    if (sourceItem.rightBarButtonItems.count > 0) {
        item.rightBarButtonItems = [self jg_cloneBarButtonItems:sourceItem.rightBarButtonItems];
    }
    
    self.unifiedNavigationItem = item;
    [self.unifiedNavigationBar setItems:@[item] animated:NO];
}

- (NSArray<UIBarButtonItem *> *)jg_cloneBarButtonItems:(NSArray<UIBarButtonItem *> *)barButtonItems {
    
    NSMutableArray<UIBarButtonItem *> *items = [NSMutableArray arrayWithCapacity:barButtonItems.count];
    for (UIBarButtonItem *barButtonItem in barButtonItems) {
        
        // 两列导航栏中的按钮已存在，不能直接复用同一对象，按标题/图标重建
        UIBarButtonItem *item = nil;
        if (barButtonItem.image) {
            item = [[UIBarButtonItem alloc] initWithImage:barButtonItem.image style:barButtonItem.style target:barButtonItem.target action:barButtonItem.action];
        } else {
            item = [[UIBarButtonItem alloc] initWithTitle:barButtonItem.title style:barButtonItem.style target:barButtonItem.target action:barButtonItem.action];
        }
        item.accessibilityLabel = barButtonItem.accessibilityLabel;
        [items addObject:item];
    }
    return items;
}

- (UIBarButtonItem *)jg_backBarButtonItem {
    
    UIBarButtonItem *item = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"chevron.left"]
                                                            style:UIBarButtonItemStylePlain
                                                           target:self
                                                           action:@selector(jg_popDetailViewController)];
    item.accessibilityLabel = @"返回";
    return item;
}

- (void)jg_popDetailViewController {
    
    UINavigationController *secondaryNavigation = [self.splitViewController viewControllerForColumn:UISplitViewControllerColumnSecondary];
    [secondaryNavigation popViewControllerAnimated:YES];
}

#pragma mark - UINavigationControllerDelegate
- (void)navigationController:(UINavigationController *)navigationController willShowViewController:(UIViewController *)viewController animated:(BOOL)animated {
    
    [self jg_syncUnifiedNavigationBar];
}

- (void)navigationController:(UINavigationController *)navigationController didShowViewController:(UIViewController *)viewController animated:(BOOL)animated {
    
    // 页面切换完成时页面自身的导航栏配色已生效，同步单栏顶部补齐区域
    [self jg_layoutSingleColumnChrome];
    [self jg_syncUnifiedNavigationBar];
}

#pragma mark - Child
- (void)jg_installChildViewController:(UIViewController *)viewController {
    
    if (!viewController || viewController.parentViewController == self) {
        return;
    }
    
    [self addChildViewController:viewController];
    viewController.view.frame = self.view.bounds;
    viewController.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:viewController.view];
    [viewController didMoveToParentViewController:self];
}

- (void)jg_removeChildViewController:(UIViewController *)viewController {
    
    if (!viewController || viewController.parentViewController != self) {
        return;
    }
    
    [viewController willMoveToParentViewController:nil];
    [viewController.view removeFromSuperview];
    [viewController removeFromParentViewController];
}

#pragma mark - Getter
- (UINavigationController *)singleColumnNavigationController {
    
    if (!_singleColumnNavigationController) {
        UIViewController *listViewController = self.listViewControllerFactory ? self.listViewControllerFactory() : [[UIViewController alloc] init];
        _singleColumnNavigationController = [[JGSDemoNavigationController alloc] initWithRootViewController:listViewController];
        // 页面切换后导航栏配色可能变化，需要同步单栏顶部补齐区域的背景色
        _singleColumnNavigationController.delegate = self;
    }
    return _singleColumnNavigationController;
}

- (UISplitViewController *)splitViewController {
    
    if (!_splitViewController) {
        
        // 右侧详情导航栈
        JGSDemoNavigationController *detailNavigation = [[JGSDemoNavigationController alloc] initWithRootViewController:[[JGSDemoDetailViewController alloc] init]];
        detailNavigation.delegate = self;
        // 两列导航栏的显示状态由 jg_applySplitNavigationBarStyle 按当前样式统一设置
        
        // 左侧列表使用独立实例，列表页选择功能后在右侧详情导航栈中展示
        UIViewController *listViewController = self.listViewControllerFactory ? self.listViewControllerFactory() : [[UIViewController alloc] init];
        if ([listViewController isKindOfClass:[JGSDemoViewController class]]) {
            ((JGSDemoViewController *)listViewController).jg_detailNavigationController = detailNavigation;
        }
        JGSDemoNavigationController *primaryNavigation = [[JGSDemoNavigationController alloc] initWithRootViewController:listViewController];
        primaryNavigation.delegate = self;
        
        _splitViewController = [[JGSDemoSplitViewController alloc] initWithPrimaryViewController:primaryNavigation secondaryViewController:detailNavigation];
    }
    return _splitViewController;
}

- (UIView *)singleColumnStatusBarBackdrop {
    
    if (!_singleColumnStatusBarBackdrop) {
        _singleColumnStatusBarBackdrop = [[UIView alloc] initWithFrame:CGRectZero];
        _singleColumnStatusBarBackdrop.backgroundColor = JGSDemoNavigationBarColor;
        _singleColumnStatusBarBackdrop.userInteractionEnabled = NO;
        _singleColumnStatusBarBackdrop.hidden = YES;
        _singleColumnStatusBarBackdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    }
    return _singleColumnStatusBarBackdrop;
}

- (UIView *)unifiedBarContainer {
    
    if (!_unifiedBarContainer) {
        _unifiedBarContainer = [[UIView alloc] init];
        _unifiedBarContainer.backgroundColor = JGSDemoNavigationBarColor;
        _unifiedBarContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    }
    return _unifiedBarContainer;
}

- (UINavigationBar *)unifiedNavigationBar {
    
    if (!_unifiedNavigationBar) {
        _unifiedNavigationBar = [[UINavigationBar alloc] initWithFrame:CGRectZero];
        _unifiedNavigationBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [self jg_configUnifiedNavigationBarAppearance];
    }
    return _unifiedNavigationBar;
}

#pragma mark - End

@end
