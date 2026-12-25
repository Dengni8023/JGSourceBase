//
//  JGSDemoSplitViewController.m
//  JGSourceBaseDemo
//

#import "JGSDemoSplitViewController.h"

@interface JGSDemoSplitViewController () <UISplitViewControllerDelegate>

@end

@implementation JGSDemoSplitViewController

#pragma mark - Life Cycle
- (instancetype)initWithPrimaryViewController:(UIViewController *)primaryViewController
                       secondaryViewController:(UIViewController *)secondaryViewController {
    
    self = [super initWithStyle:UISplitViewControllerStyleDoubleColumn];
    if (self) {
        
        // 左右并排展示，左侧列表宽度相对固定，右侧自适应剩余空间
        self.preferredSplitBehavior = UISplitViewControllerSplitBehaviorTile;
        self.preferredDisplayMode = UISplitViewControllerDisplayModeOneBesideSecondary;
        self.preferredPrimaryColumnWidthFraction = 0.5f;
//        self.minimumPrimaryColumnWidth = 280.f;
//        self.maximumPrimaryColumnWidth = 400.f;
        self.presentsWithGesture = YES;
        self.delegate = self;
        
        [self setViewController:primaryViewController forColumn:UISplitViewControllerColumnPrimary];
        [self setViewController:secondaryViewController forColumn:UISplitViewControllerColumnSecondary];
    }
    return self;
}

#pragma mark - UISplitViewControllerDelegate
- (BOOL)splitViewController:(UISplitViewController *)splitViewController
collapseSecondaryViewController:(UIViewController *)secondaryViewController
      ontoPrimaryViewController:(UIViewController *)primaryViewController {
    
    // 右侧详情保持展示，不折叠到左侧列表
    return NO;
}

#pragma mark - End

@end
