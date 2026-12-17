import UIKit

/// Root tab container: five fixed tabs, always docked at the bottom (PRD §3.1, §4.3).
///
/// We intentionally do not subclass `UITabBarController`: iPadOS 18+ / 27 keeps rendering its
/// tab bar at the top (and as a sidebar when large), which conflicts with the requirement of a
/// fixed bottom tab bar that never collapses into a sidebar. This container owns the five
/// navigation stacks, keeps them alive for state preservation, and pairs them with
/// `JGSBottomTabBarView` pinned to the bottom edge on every device.
final class JGSMainTabBarController: UIViewController, JGSBottomTabBarViewDelegate {

    private(set) var selectedIndex: Int = 0
    private var tabControllers: [JGSBaseNavigationController] = []
    private var customTabBar: JGSBottomTabBarView?
    private var tabBarHeightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas

        // Reserve space for the custom bottom bar content. UIKit adds the home indicator
        // inset on top of this, and children inherit the expanded safe area.
        additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 0, bottom: JGSBottomTabBarView.contentHeight, right: 0)

        configureTabs()
        configureCustomTabBar()
        selectTab(at: LabSettings.shared.selectedTabIndex)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutCustomTabBar()
    }

    // MARK: - Setup

    private func configureTabs() {
        for tab in JGSFeatureRegistry.tabs {
            let root = JGSAdaptiveTabController(tab: tab)
            let navigation = JGSBaseNavigationController(rootViewController: root)
            navigation.navigationBar.prefersLargeTitles = false
            navigation.hidesBarsOnSwipe = false
            navigation.hidesBarsOnTap = false
            navigation.hidesBarsWhenVerticallyCompact = false
            navigation.navigationBar.accessibilityIdentifier = "nav.\(tab.id)"

            addChild(navigation)
            navigation.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(navigation.view)
            NSLayoutConstraint.activate([
                navigation.view.topAnchor.constraint(equalTo: view.topAnchor),
                navigation.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                navigation.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                navigation.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
            navigation.didMove(toParent: self)
            navigation.view.isHidden = true
            tabControllers.append(navigation)
        }
    }

    private func configureCustomTabBar() {
        let bar = JGSBottomTabBarView(tabs: JGSFeatureRegistry.tabs, selectedIndex: LabSettings.shared.selectedTabIndex)
        bar.delegate = self
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)

        let heightConstraint = bar.heightAnchor.constraint(equalToConstant: JGSBottomTabBarView.contentHeight)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            heightConstraint,
        ])
        tabBarHeightConstraint = heightConstraint
        customTabBar = bar
    }

    private func layoutCustomTabBar() {
        guard let customTabBar else { return }
        let windowBottomInset = view.window?.safeAreaInsets.bottom ?? 0
        let height = JGSBottomTabBarView.contentHeight + windowBottomInset
        if let constraint = tabBarHeightConstraint, abs(constraint.constant - height) > 0.5 {
            constraint.constant = height
            view.setNeedsLayout()
        }
        view.bringSubviewToFront(customTabBar)
    }

    func selectTab(at index: Int) {
        guard tabControllers.indices.contains(index) else { return }
        selectedIndex = index
        for (itemIndex, controller) in tabControllers.enumerated() {
            controller.view.isHidden = itemIndex != index
        }
        customTabBar?.setSelectedIndex(index)
        LabSettings.shared.selectedTabIndex = index
        view.setNeedsLayout()
    }

    // MARK: - JGSBottomTabBarViewDelegate

    func bottomTabBar(_ tabBar: JGSBottomTabBarView, didSelect index: Int) {
        selectTab(at: index)
    }
}
