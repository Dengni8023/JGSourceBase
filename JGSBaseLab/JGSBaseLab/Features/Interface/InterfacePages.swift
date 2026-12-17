import UIKit

/// Page factories for the Interface tab (U01–U04).
enum InterfacePages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "U01": { U01HUDLabViewController(page: $0) },
        "U02": { U02AlertLabViewController(page: $0) },
        "U03": { U03StringURLLabViewController(page: $0) },
        "U04": { U04ColorImageLabViewController(page: $0) },
    ]
}
