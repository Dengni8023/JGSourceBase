import UIKit

/// Page factories for the Foundation tab (B01–B05, PRD §5.4).
enum FoundationPages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "B01": { B01KeychainLabViewController(page: $0) },
        "B02": { B02UserDefaultsLabViewController(page: $0) },
        "B03": { B03JSONLabViewController(page: $0) },
        "B04": { B04CollectionsLabViewController(page: $0) },
        "B05": { B05LogFileLabViewController(page: $0) },
    ]
}
