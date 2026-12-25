//
//  JGSDeviceDemoVC.m
//  JGSourceBaseDemo
//
//  Created by 梅继高 on 2022/5/31.
//

#import "JGSDeviceDemoVC.h"

@interface JGSDeviceDemoVC ()

@property (nonatomic, weak) UILabel *infoLabel;

@end

@implementation JGSDeviceDemoVC

- (void)viewDidLoad {
    [super viewDidLoad];
    // Do any additional setup after loading the view.
	
	self.title = @"Device";
    
#ifdef JGSDevice_h
    UILabel *infoLabel = [[UILabel alloc] init];
    self.infoLabel = infoLabel;
    infoLabel.numberOfLines = 0;
    infoLabel.textColor = [UIColor darkTextColor];
    infoLabel.textAlignment = NSTextAlignmentLeft;
    infoLabel.font = [UIFont systemFontOfSize:16];
    [self.view addSubview:infoLabel];
    infoLabel.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *safeArea = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [infoLabel.centerYAnchor constraintEqualToAnchor:self.tableView.centerYAnchor],
        // 分屏模式下右侧视图为全宽绘制、由安全区裁切，内容必须相对安全区布局
        [infoLabel.leftAnchor constraintEqualToAnchor:safeArea.leftAnchor constant:16],
        [infoLabel.rightAnchor constraintEqualToAnchor:safeArea.rightAnchor constant:-16],
        [infoLabel.topAnchor constraintGreaterThanOrEqualToAnchor:self.tableView.topAnchor],
    ]];
#endif
}

#ifdef JGSDevice_h
- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	
	self.textView.text = nil;
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
    
    NSDictionary *infoDict = @{
        @"设备越狱": [JGSDevice isDeviceJailbroken] == JGSDeviceJailbrokenIsBroken ? @"YES": @"NO",
        @"APP重签名": [JGSDevice isAPPResigned:@[@"Z28L6TKG58"]] ? @"YES": @"NO",
        @"模拟器": [JGSDevice isSimulator] ? @"YES": @"NO",
        @"User-Agent system": [JGSDevice sysUserAgent],
        @"User-Agent custom": [JGSDevice appUserAgent],
        @"Device": [NSString stringWithFormat:@"%@ -> %@", [JGSDevice deviceMachine], [JGSDevice deviceModel]],
        @"机型标识": [JGSDevice deviceMachineIdentifier],
        @"折叠设备": [JGSDevice isFoldableDevice] ? @"YES" : @"NO",
        @"设备姿态": [JGSDevice postureString],
        @"铰链状态": @([JGSDevice currentHingeStatus]),
        @"铰链角度": [NSString stringWithFormat:@"%.1f°", [JGSDevice currentHingeAngle] * 180.f / M_PI],
        @"窗口尺寸": NSStringFromCGSize(JGSWindowSize()),
        @"device Id": [JGSDevice deviceId],
        @"device idfa": [JGSDevice idfa],
    };
    
#ifdef JGSCategory_NSObject_h
    NSString *infoJSON = [infoDict jg_JSONStringWithOptions:(NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys) error:nil];
#else
    NSData *data = [NSJSONSerialization dataWithJSONObject:infoDict options:(NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys) error:nil];
    NSString *infoJSON = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
#endif
    
    //self.infoLabel.text = [NSString stringWithFormat:@"网络是否连接： %@\n网络类型: %@", [netInfo jg_stringForKey:@"Reachable"], [netInfo jg_stringForKey:@"Network Type"]];
    self.infoLabel.text = infoJSON;
    JGSDemoShowConsoleLog(self, @"%@", infoJSON);
    JGSDemoShowConsoleLog(self, @"appInfo: %@", [JGSDevice appInfo]);
    JGSDemoShowConsoleLog(self, @"deviceInfo: %@", [JGSDevice deviceInfo]);
}

#endif

@end
