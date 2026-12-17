import UIKit

/// Navigation controller used by every tab.
///
/// 1. Keeps the system navigation bar visible at all times (PRD §4.4).
/// 2. Fills the status-bar gap on iPhone Duo outer screen / expanded landscape where
///    the status bar is overlay style, so the bar appears attached to the top edge.
final class JGSBaseNavigationController: UINavigationController {

    private let statusBarBackdrop = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationBar.prefersLargeTitles = false
        navigationBar.isTranslucent = false
        view.backgroundColor = JGSTheme.bgCanvas

        statusBarBackdrop.isUserInteractionEnabled = false
        statusBarBackdrop.isHidden = true
        view.insertSubview(statusBarBackdrop, belowSubview: navigationBar)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateStatusBarBackdrop()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateStatusBarBackdrop()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateStatusBarBackdrop()
    }

    func updateStatusBarBackdrop() {
        guard isViewLoaded, let window = view.window, !navigationBar.isHidden else {
            statusBarBackdrop.isHidden = true
            return
        }

        let barFrameInWindow = navigationBar.convert(navigationBar.bounds, to: window)
        // Window safe area top is the status bar bottom on regular phones, and 0 on devices
        // using the overlay status bar style (iPhone Duo outer screen / expanded landscape).
        let gap = barFrameInWindow.minY - window.safeAreaInsets.top
        guard barFrameInWindow.height > 0, gap > 0.5 else {
            statusBarBackdrop.isHidden = true
            return
        }

        statusBarBackdrop.isHidden = false
        statusBarBackdrop.backgroundColor = JGSTheme.navBackground.resolvedColor(with: traitCollection)
        statusBarBackdrop.frame = view.convert(
            CGRect(x: 0, y: 0, width: window.bounds.width, height: gap),
            from: window
        )
        view.bringSubviewToFront(statusBarBackdrop)
    }
}
