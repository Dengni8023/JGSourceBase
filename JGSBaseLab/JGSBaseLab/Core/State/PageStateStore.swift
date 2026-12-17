import Foundation

/// In-memory page state cache (PRD §4.5 状态保持). Main-thread use only.
final class PageStateStore {
    static let shared = PageStateStore()

    private var storage: [String: Any] = [:]

    private init() {}

    func setState(_ value: Any?, for pageID: String) {
        if let value {
            storage[pageID] = value
        } else {
            storage.removeValue(forKey: pageID)
        }
    }

    func state(for pageID: String) -> Any? {
        storage[pageID]
    }

    func removeState(for pageID: String) {
        storage.removeValue(forKey: pageID)
    }

    func removeAll() {
        storage.removeAll()
    }

    /// Number of pages currently holding cached input / scroll state (shown in V04).
    var cachedPageCount: Int {
        storage.count
    }
}
