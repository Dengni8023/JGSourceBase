import UIKit

/// Page factories for the Security tab.
enum SecurityPages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "S01": { S01AESLabViewController(page: $0) },
        "S02": { S02RSALabViewController(page: $0) },
        "S03": { S03HashBase64LabViewController(page: $0) },
        "S04": { S04SecurityKeyboardViewController(page: $0) },
        "S05": { S05IntegrityCheckViewController(page: $0) },
    ]
}
