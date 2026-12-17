import UIKit
import JGSourceBase

/// Per-tab adaptive container (PRD §4.2, §4.5, §4.7).
///
/// Layout decision is driven purely by horizontal size class + window width + fold posture:
/// - compact width (iPhone, folded iPhone Duo, narrow iPad window): single column, push detail
/// - regular width, window >= 600pt (iPad, expanded iPhone Duo): 50/50 equal split
///
/// The navigation bar belongs to the tab's single `UINavigationController`, so it naturally spans
/// both columns (通栏) while the bottom tab bar stays untouched. The container itself only
/// switches which page is hosted in the right panel.
final class JGSAdaptiveTabController: UIViewController, JGSFeatureListViewControllerDelegate {

    let tabDescriptor: JGSTabDescriptor

    private let leftPanel = UIView()
    private let rightPanel = UIView()
    private let separatorView = UIView()
    private let listViewController: JGSFeatureListViewController

    private var detailViewController: UIViewController?
    private var selectedPage: JGSFeaturePage?

    private var isSplitActive = false
    private var hasAppliedLayout = false
    private var layoutRefreshScheduled = false

    private var splitWidthConstraints: [NSLayoutConstraint] = []
    private var singleWidthConstraints: [NSLayoutConstraint] = []

    init(tab: JGSTabDescriptor) {
        self.tabDescriptor = tab
        self.listViewController = JGSFeatureListViewController(tab: tab)
        super.init(nibName: nil, bundle: nil)
        self.title = tabDescriptor.title
        self.navigationItem.largeTitleDisplayMode = .never

        restoreSelectedPage()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas
        view.accessibilityIdentifier = "adaptive.container.\(tabDescriptor.id)"
        edgesForExtendedLayout = .all
        extendedLayoutIncludesOpaqueBars = true

        configurePanels()
        configureConstraints()
        installListViewController()
        updateNavigationChrome()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePostureDidChange(_:)),
            name: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateNavigationChrome()
        if hasAppliedLayout, shouldUseSplitLayout() != isSplitActive {
            scheduleLayoutRefresh(animated: false)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.width > 0 else { return }
        let desired = shouldUseSplitLayout()
        if !hasAppliedLayout || desired != isSplitActive {
            scheduleLayoutRefresh(animated: hasAppliedLayout)
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.scheduleLayoutRefresh(animated: false)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass {
            scheduleLayoutRefresh(animated: hasAppliedLayout)
        }
    }

    // MARK: - Setup

    private func configurePanels() {
        leftPanel.translatesAutoresizingMaskIntoConstraints = false
        leftPanel.backgroundColor = JGSTheme.bgCanvas
        leftPanel.clipsToBounds = true
        leftPanel.accessibilityIdentifier = "adaptive.left.\(tabDescriptor.id)"
        view.addSubview(leftPanel)

        rightPanel.translatesAutoresizingMaskIntoConstraints = false
        rightPanel.backgroundColor = JGSTheme.bgCanvas
        rightPanel.clipsToBounds = true
        rightPanel.isHidden = true
        rightPanel.accessibilityIdentifier = "adaptive.right.\(tabDescriptor.id)"
        view.addSubview(rightPanel)

        separatorView.translatesAutoresizingMaskIntoConstraints = false
        separatorView.backgroundColor = JGSTheme.separator
        separatorView.isHidden = true
        separatorView.isAccessibilityElement = false
        view.addSubview(separatorView)
    }

    private func configureConstraints() {
        splitWidthConstraints = [
            leftPanel.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.5),
            rightPanel.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.5),
        ]
        singleWidthConstraints = [
            leftPanel.widthAnchor.constraint(equalTo: view.widthAnchor),
            rightPanel.widthAnchor.constraint(equalTo: view.widthAnchor),
        ]

        NSLayoutConstraint.activate([
            leftPanel.topAnchor.constraint(equalTo: view.topAnchor),
            leftPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            leftPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor),

            rightPanel.topAnchor.constraint(equalTo: view.topAnchor),
            rightPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            rightPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            separatorView.topAnchor.constraint(equalTo: view.topAnchor),
            separatorView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            separatorView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            separatorView.widthAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth),
        ])

        NSLayoutConstraint.activate(singleWidthConstraints)
    }

    private func installListViewController() {
        addChild(listViewController)
        listViewController.view.translatesAutoresizingMaskIntoConstraints = false
        leftPanel.addSubview(listViewController.view)
        NSLayoutConstraint.activate([
            listViewController.view.topAnchor.constraint(equalTo: leftPanel.topAnchor),
            listViewController.view.leadingAnchor.constraint(equalTo: leftPanel.leadingAnchor),
            listViewController.view.trailingAnchor.constraint(equalTo: leftPanel.trailingAnchor),
            listViewController.view.bottomAnchor.constraint(equalTo: leftPanel.bottomAnchor),
        ])
        listViewController.didMove(toParent: self)
        listViewController.delegate = self
    }

    private func restoreSelectedPage() {
        if let storedID = LabSettings.shared.lastSelectedPageID(forTabID: tabDescriptor.id),
           let storedPage = tabDescriptor.page(withID: storedID) {
            selectedPage = storedPage
        } else {
            selectedPage = tabDescriptor.defaultPage
        }
        listViewController.setSelectedPageID(selectedPage?.id)
    }

    // MARK: - Layout Decision (PRD §4.2)

    private func shouldUseSplitLayout() -> Bool {
        let window = view.window ?? JGSKeyWindow()
        let size = window?.bounds.size ?? JGSWindowSize()
        guard size.width >= JGSTheme.Metrics.splitMinimumWidth else { return false }

        let sizeClass = window?.traitCollection.horizontalSizeClass ?? traitCollection.horizontalSizeClass
        guard sizeClass == .regular else { return false }

        guard !(JGSDevice.isFoldableDevice() && JGSDevice.currentPosture() == .folded) else { return false }
        return true
    }

    private func scheduleLayoutRefresh(animated: Bool) {
        guard !layoutRefreshScheduled else { return }
        layoutRefreshScheduled = true
        DispatchQueue.main.async { [weak self] in
            self?.layoutRefreshScheduled = false
            self?.applyLayout(animated: animated)
        }
    }

    private func applyLayout(animated: Bool) {
        guard isViewLoaded, view.bounds.width > 0 else { return }
        let shouldSplit = shouldUseSplitLayout()

        if hasAppliedLayout && shouldSplit == isSplitActive {
            updateNavigationChrome()
            return
        }

        let navigation = navigationController

        // Single-column detail page -> split: pop back to the container and show the same page on the right.
        if shouldSplit, let navigation, navigation.topViewController !== self {
            navigation.popToRootViewController(animated: false)
        }

        isSplitActive = shouldSplit
        let wasFirstLayout = !hasAppliedLayout
        hasAppliedLayout = true

        NSLayoutConstraint.deactivate(shouldSplit ? singleWidthConstraints : splitWidthConstraints)
        NSLayoutConstraint.activate(shouldSplit ? splitWidthConstraints : singleWidthConstraints)

        separatorView.isHidden = !shouldSplit
        rightPanel.isHidden = !shouldSplit

        if shouldSplit {
            showDetailPage(selectedPage)
        } else {
            removeDetailPage()
        }

        listViewController.setSelectedPageID(selectedPage?.id)
        updateNavigationChrome()
        view.setNeedsLayout()
        view.layoutIfNeeded()

        // Keep the top status-bar backdrop in sync after layout switches.
        (navigation as? JGSBaseNavigationController)?.updateStatusBarBackdrop()

        if !wasFirstLayout || animated {
            NSLog("[JGSBaseLab] layout tab=%@ mode=%@ width=%.1f", tabDescriptor.id, shouldSplit ? "split" : "single", view.bounds.width)
        }
    }

    // MARK: - Detail Hosting

    private func showDetailPage(_ page: JGSFeaturePage?) {
        guard let page else {
            removeDetailPage()
            return
        }
        if let current = detailViewController as? JGSBasePageViewController, current.pageID == page.id {
            return
        }
        removeDetailPage()

        let controller = page.makeViewController(page)
        detailViewController = controller
        addChild(controller)
        controller.view.translatesAutoresizingMaskIntoConstraints = false
        rightPanel.addSubview(controller.view)
        NSLayoutConstraint.activate([
            controller.view.topAnchor.constraint(equalTo: rightPanel.topAnchor),
            controller.view.leadingAnchor.constraint(equalTo: rightPanel.leadingAnchor),
            controller.view.trailingAnchor.constraint(equalTo: rightPanel.trailingAnchor),
            controller.view.bottomAnchor.constraint(equalTo: rightPanel.bottomAnchor),
        ])
        controller.didMove(toParent: self)
    }

    private func removeDetailPage() {
        guard let controller = detailViewController else { return }
        controller.willMove(toParent: nil)
        controller.view.removeFromSuperview()
        controller.removeFromParent()
        detailViewController = nil
    }

    // MARK: - Navigation Chrome (PRD §4.4)

    private func updateNavigationChrome() {
        guard isViewLoaded else { return }
        if isSplitActive, let page = selectedPage {
            navigationItem.title = page.title
            navigationItem.rightBarButtonItems = (detailViewController as? JGSBasePageViewController)?.pageRightBarButtonItems ?? []
        } else {
            navigationItem.title = tabDescriptor.title
            navigationItem.rightBarButtonItems = []
        }
        navigationItem.largeTitleDisplayMode = .never
    }

    // MARK: - Events

    @objc private func handlePostureDidChange(_ notification: Notification) {
        // Window geometry may not be final when the notification is posted; refresh on the next runloop.
        DispatchQueue.main.async { [weak self] in
            self?.scheduleLayoutRefresh(animated: true)
        }
    }

    // MARK: - JGSFeatureListViewControllerDelegate

    func featureList(_ controller: JGSFeatureListViewController, didSelect page: JGSFeaturePage) {
        let isNewPage = selectedPage?.id != page.id
        selectedPage = page
        LabSettings.shared.setLastSelectedPageID(page.id, forTabID: tabDescriptor.id)
        listViewController.setSelectedPageID(page.id)

        if isSplitActive {
            if isNewPage || detailViewController == nil {
                showDetailPage(page)
            }
            updateNavigationChrome()
        } else {
            let detail = page.makeViewController(page)
            navigationController?.pushViewController(detail, animated: true)
        }
    }
}
