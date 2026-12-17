//
//  JGSFeatureListViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:20.
//  Modified by 梅继高 on 2026/12/16 22:23.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：功能菜单列表页，渲染分组与页面行，在单栏或左列承载点击选中。
//

import UIKit

protocol JGSFeatureListViewControllerDelegate: AnyObject {
    func featureList(_ controller: JGSFeatureListViewController, didSelect page: JGSFeaturePage)
}

/// Page menu shown as the single-column root and as the left column in split layout.
final class JGSFeatureListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let tabDescriptor: JGSTabDescriptor
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let cellReuseIdentifier = "JGSFeaturePageCell"
    private var selectedPageID: String?

    weak var delegate: JGSFeatureListViewControllerDelegate?

    init(tab: JGSTabDescriptor) {
        self.tabDescriptor = tab
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas
        view.accessibilityIdentifier = "list.container.\(tabDescriptor.id)"

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.accessibilityIdentifier = "list.\(tabDescriptor.id)"
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 88
        tableView.estimatedSectionHeaderHeight = 44
        tableView.sectionHeaderHeight = UITableView.automaticDimension
        tableView.keyboardDismissMode = .onDrag
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        tableView.register(JGSFeaturePageCell.self, forCellReuseIdentifier: cellReuseIdentifier)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    func setSelectedPageID(_ pageID: String?) {
        guard selectedPageID != pageID else { return }
        selectedPageID = pageID
        for case let cell as JGSFeaturePageCell in tableView.visibleCells {
            cell.setSelectionActive(cell.pageID == pageID)
        }
    }

    // MARK: - UITableViewDataSource

    func numberOfSections(in tableView: UITableView) -> Int {
        tabDescriptor.groups.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        tabDescriptor.groups[section].pages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: cellReuseIdentifier, for: indexPath) as? JGSFeaturePageCell else {
            return UITableViewCell()
        }
        let page = page(for: indexPath)
        cell.configure(with: page, isActive: page.id == selectedPageID)
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let container = UIView()
        container.backgroundColor = .clear
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.sectionHeader
        label.textColor = JGSTheme.textSecondary
        label.text = tabDescriptor.groups[section].title
        label.numberOfLines = 0
        container.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 16),
            label.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -6),
        ])
        return container
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        let selected = page(for: indexPath)
        setSelectedPageID(selected.id)
        delegate?.featureList(self, didSelect: selected)
    }

    private func page(for indexPath: IndexPath) -> JGSFeaturePage {
        tabDescriptor.groups[indexPath.section].pages[indexPath.row]
    }
}

/// Card-style row used by the feature list.
final class JGSFeaturePageCell: UITableViewCell {

    private let cardView = UIView()
    private let selectionBar = UIView()
    private let iconContainer = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private var isSelectionActive = false

    private(set) var pageID: String?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none

        cardView.translatesAutoresizingMaskIntoConstraints = false
        cardView.layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        cardView.layer.cornerCurve = .continuous
        cardView.layer.borderWidth = 0.5
        cardView.isAccessibilityElement = false
        contentView.addSubview(cardView)

        selectionBar.translatesAutoresizingMaskIntoConstraints = false
        selectionBar.backgroundColor = JGSTheme.brandPrimary
        selectionBar.layer.cornerRadius = 1.5
        selectionBar.layer.cornerCurve = .continuous
        selectionBar.isHidden = true
        cardView.addSubview(selectionBar)

        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        iconContainer.layer.cornerRadius = 9
        iconContainer.layer.cornerCurve = .continuous
        iconContainer.isAccessibilityElement = false

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = JGSTheme.brandPrimary
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        iconView.isAccessibilityElement = false
        iconContainer.addSubview(iconView)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.rowTitle
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.caption
        subtitleLabel.textColor = JGSTheme.textSecondary
        subtitleLabel.numberOfLines = 0

        let textStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .fill

        let rowStack = UIStackView(arrangedSubviews: [iconContainer, textStack])
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        rowStack.axis = .horizontal
        rowStack.spacing = 12
        rowStack.alignment = .center
        cardView.addSubview(rowStack)

        NSLayoutConstraint.activate([
            cardView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            cardView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            cardView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            cardView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),

            selectionBar.leadingAnchor.constraint(equalTo: cardView.leadingAnchor),
            selectionBar.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            selectionBar.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
            selectionBar.widthAnchor.constraint(equalToConstant: 3),

            iconContainer.widthAnchor.constraint(equalToConstant: 36),
            iconContainer.heightAnchor.constraint(equalToConstant: 36),
            iconView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconContainer.centerYAnchor),

            rowStack.leadingAnchor.constraint(equalTo: cardView.leadingAnchor, constant: 14),
            rowStack.trailingAnchor.constraint(equalTo: cardView.trailingAnchor, constant: -14),
            rowStack.topAnchor.constraint(equalTo: cardView.topAnchor, constant: 12),
            rowStack.bottomAnchor.constraint(equalTo: cardView.bottomAnchor, constant: -12),
        ])

        applySelectionAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with page: JGSFeaturePage, isActive: Bool) {
        pageID = page.id
        iconView.image = UIImage(systemName: page.symbolName) ?? UIImage(systemName: "circle")
        titleLabel.text = page.title
        subtitleLabel.text = page.subtitle
        isSelectionActive = isActive
        applySelectionAppearance()
        accessibilityIdentifier = "page.row.\(page.id)"
        accessibilityLabel = "\(page.title)，\(page.subtitle)"
        accessibilityTraits = isActive ? [.button, .selected] : [.button]
    }

    func setSelectionActive(_ active: Bool) {
        guard isSelectionActive != active else { return }
        isSelectionActive = active
        applySelectionAppearance()
        accessibilityTraits = active ? [.button, .selected] : [.button]
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applySelectionAppearance()
    }

    private func applySelectionAppearance() {
        cardView.backgroundColor = isSelectionActive ? JGSTheme.brandTint(0.08) : JGSTheme.bgCard
        let borderColor = isSelectionActive ? JGSTheme.brandPrimary : JGSTheme.separator
        cardView.layer.borderColor = borderColor.resolvedColor(with: traitCollection).cgColor
        cardView.layer.borderWidth = isSelectionActive ? 1 : 0.5

        selectionBar.isHidden = !isSelectionActive
        selectionBar.backgroundColor = JGSTheme.brandPrimary

        iconContainer.backgroundColor = JGSTheme.brandTint(isSelectionActive ? 0.18 : 0.10)
        iconView.tintColor = JGSTheme.brandPrimary
        titleLabel.textColor = isSelectionActive ? JGSTheme.brandPrimary : JGSTheme.textPrimary
    }
}
