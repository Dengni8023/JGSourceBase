import UIKit

/// Page factories for the Device tab (D01–D06).
enum DevicePages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "D01": { D01DeviceOverviewViewController(page: $0) },
        "D02": { D02DeviceIdentityViewController(page: $0) },
        "D03": { D03PostureViewController(page: $0) },
        "D04": { D04WindowSafeAreaViewController(page: $0) },
        "D05": { D05EnvironmentCheckViewController(page: $0) },
        "D06": { D06ReachabilityViewController(page: $0) },
    ]
}
