//
//  JGSDemoDetailViewController.m
//  JGSourceBaseDemo
//

#import "JGSDemoDetailViewController.h"
#import "JGSDemoViewController.h"
@import JGSourceBase;

@interface JGSDemoDetailViewController ()

@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) UILabel *infoLabel;

@end

@implementation JGSDemoDetailViewController

#pragma mark - Life Cycle
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    
    // 与列表页保持一致的导航栏样式（分屏模式下右侧导航栏同样为彩色背景）
    UINavigationBar *navigationBar = self.navigationController.navigationBar;
    navigationBar.tintColor = [UIColor whiteColor];
    navigationBar.barTintColor = JGSDemoNavigationBarColor;
    navigationBar.titleTextAttributes = JGSDemoTitleTextAttributes();
    
    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *appearance = [[UINavigationBarAppearance alloc] init];
        [appearance configureWithOpaqueBackground];
        appearance.backgroundColor = JGSDemoNavigationBarColor;
        appearance.titleTextAttributes = JGSDemoTitleTextAttributes();
        navigationBar.standardAppearance = appearance;
        navigationBar.scrollEdgeAppearance = appearance;
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    self.title = @"详情";
    self.view.backgroundColor = [UIColor colorWithWhite:0.96 alpha:1.f];
    
    // 分屏模式下右侧视图为全宽绘制、由安全区裁切，内容必须相对安全区布局
    [self.view addSubview:self.cardView];
    self.cardView.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.cardView.leftAnchor constraintEqualToAnchor:safeArea.leftAnchor constant:24],
        [self.cardView.rightAnchor constraintEqualToAnchor:safeArea.rightAnchor constant:-24],
        [self.cardView.centerYAnchor constraintEqualToAnchor:safeArea.centerYAnchor],
    ]];
    
    [self.cardView addSubview:self.titleLabel];
    [self.cardView addSubview:self.hintLabel];
    [self.cardView addSubview:self.infoLabel];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.hintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.infoLabel.translatesAutoresizingMaskIntoConstraints = NO;
    
    [NSLayoutConstraint activateConstraints:@[
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.cardView.topAnchor constant:24],
        [self.titleLabel.leftAnchor constraintEqualToAnchor:self.cardView.leftAnchor constant:20],
        [self.titleLabel.rightAnchor constraintEqualToAnchor:self.cardView.rightAnchor constant:-20],
        [self.hintLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:12],
        [self.hintLabel.leftAnchor constraintEqualToAnchor:self.cardView.leftAnchor constant:20],
        [self.hintLabel.rightAnchor constraintEqualToAnchor:self.cardView.rightAnchor constant:-20],
        [self.infoLabel.topAnchor constraintEqualToAnchor:self.hintLabel.bottomAnchor constant:20],
        [self.infoLabel.leftAnchor constraintEqualToAnchor:self.cardView.leftAnchor constant:20],
        [self.infoLabel.rightAnchor constraintEqualToAnchor:self.cardView.rightAnchor constant:-20],
        [self.infoLabel.bottomAnchor constraintEqualToAnchor:self.cardView.bottomAnchor constant:-24],
    ]];
    
    // 折叠/展开、旋转后刷新展示信息
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(jg_postureDidChange:) name:JGSDevicePostureDidChangeNotification object:nil];
    
    [self jg_reloadDeviceInfo];
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    
    [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> _Nonnull context) {
        [self jg_reloadDeviceInfo];
    }];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    
    if (previousTraitCollection.horizontalSizeClass != self.traitCollection.horizontalSizeClass) {
        [self jg_reloadDeviceInfo];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    
    // 多行 Label 在自动布局下需明确最大宽度，否则首次布局高度为 0
    CGFloat maxWidth = MAX(CGRectGetWidth(self.cardView.bounds) - 40.f, 0);
    if (maxWidth > 0 && fabs(self.hintLabel.preferredMaxLayoutWidth - maxWidth) > 0.5f) {
        self.hintLabel.preferredMaxLayoutWidth = maxWidth;
        self.infoLabel.preferredMaxLayoutWidth = maxWidth;
        [self.view setNeedsLayout];
    }
}

#pragma mark - Notification
- (void)jg_postureDidChange:(NSNotification *)noti {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self jg_reloadDeviceInfo];
    });
}

#pragma mark - Info
- (void)jg_reloadDeviceInfo {
    
    NSString *hingeStatus = @"未提供（非折叠设备或系统版本过低）";
    switch ([JGSDevice currentHingeStatus]) {
        case JGSDeviceHingeStatusClosed:
            hingeStatus = @"折叠（Closed）";
            break;
            
        case JGSDeviceHingeStatusPartiallyOpen:
            hingeStatus = @"半展开（PartiallyOpen）";
            break;
            
        case JGSDeviceHingeStatusFullyOpen:
            hingeStatus = @"完全展开（FullyOpen）";
            break;
            
        default:
            break;
    }
    
    CGSize size = self.view.bounds.size;
    self.infoLabel.text = [NSString stringWithFormat:
                           @"设备类型：%@\n"
                           @"当前姿态：%@\n"
                           @"铰链状态：%@\n"
                           @"铰链角度：%.1f°\n"
                           @"窗口尺寸：%.0f × %.0f",
                           [JGSDevice isFoldableDevice] ? @"折叠设备（iPhone Duo）" : @"非折叠设备",
                           [JGSDevice postureString],
                           hingeStatus,
                           [JGSDevice currentHingeAngle] * 180.f / M_PI,
                           size.width, size.height];
}

#pragma mark - Getter
- (UIView *)cardView {
    
    if (!_cardView) {
        _cardView = [[UIView alloc] init];
        _cardView.backgroundColor = [UIColor colorWithWhite:1.f alpha:1.f];
        _cardView.layer.cornerRadius = 12.f;
        _cardView.layer.masksToBounds = YES;
    }
    return _cardView;
}

- (UILabel *)titleLabel {
    
    if (!_titleLabel) {
        _titleLabel = [[UILabel alloc] init];
        _titleLabel.text = @"iPhone Duo 展开态横屏 - 左右分屏";
        _titleLabel.font = [UIFont boldSystemFontOfSize:18];
        _titleLabel.textColor = [UIColor darkTextColor];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.numberOfLines = 0;
    }
    return _titleLabel;
}

- (UILabel *)hintLabel {
    
    if (!_hintLabel) {
        _hintLabel = [[UILabel alloc] init];
        _hintLabel.text = @"左侧为功能列表，选择后在此处展示对应功能页面；\n折叠或展开态竖屏时自动切换为普通直板机单栏 UI。";
        _hintLabel.font = [UIFont systemFontOfSize:14];
        _hintLabel.textColor = [UIColor grayColor];
        _hintLabel.numberOfLines = 0;
        _hintLabel.textAlignment = NSTextAlignmentCenter;
    }
    return _hintLabel;
}

- (UILabel *)infoLabel {
    
    if (!_infoLabel) {
        _infoLabel = [[UILabel alloc] init];
        _infoLabel.font = [UIFont systemFontOfSize:14];
        _infoLabel.textColor = [UIColor darkGrayColor];
        _infoLabel.numberOfLines = 0;
    }
    return _infoLabel;
}

#pragma mark - End

@end
