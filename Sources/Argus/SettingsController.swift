import AppKit
import ArgusCore

final class SettingsController: NSViewController {
    private struct Row {
        let stack: NSStackView
        let toggle: NSButton
        let up: NSButton
        let down: NSButton
    }

    private unowned let model: AppDelegate
    private var rows: [Metric: Row] = [:]
    private let metricList = NSStackView()
    private let errorLabel = NSTextField(labelWithString: "")
    private let presentation = NSSegmentedControl(
        labels: Presentation.allCases.map(\.title), trackingMode: .selectOne,
        target: nil, action: #selector(changePresentation(_:))
    )

    init(model: AppDelegate) {
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        let heading = NSTextField(labelWithString: "Menu Bar Metrics")
        heading.font = .systemFont(ofSize: 20, weight: .semibold)
        let explanation = NSTextField(labelWithString: "Choose which metrics appear and set their order.")
        explanation.textColor = .secondaryLabelColor

        metricList.orientation = .vertical
        metricList.alignment = .leading
        metricList.spacing = 8
        for metric in Metric.allCases {
            let toggle = NSButton(checkboxWithTitle: metric.title, target: self,
                                  action: #selector(toggleMetric(_:)))
            toggle.identifier = NSUserInterfaceItemIdentifier(metric.rawValue)
            let up = moveButton(metric, up: true)
            let down = moveButton(metric, up: false)
            let row = NSStackView(views: [toggle, NSView(), up, down])
            toggle.setContentHuggingPriority(.defaultHigh, for: .horizontal)
            rows[metric] = Row(stack: row, toggle: toggle, up: up, down: down)
            row.widthAnchor.constraint(equalToConstant: 380).isActive = true
        }

        presentation.target = self
        presentation.setAccessibilityLabel("Presentation")
        let style = NSStackView(views: [NSTextField(labelWithString: "Presentation"), presentation])
        errorLabel.textColor = .systemRed

        let content = NSStackView(views: [heading, explanation, metricList, style, errorLabel])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 14
        content.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)
        view = content
        render()
        preferredContentSize = content.fittingSize
    }

    func render() {
        let settings = model.settings
        // Keep existing controls in place when only selection or presentation changes.
        let orderedRows = settings.order.compactMap { rows[$0]?.stack }
        if metricList.arrangedSubviews != orderedRows {
            let focused = view.window?.firstResponder as? NSView
            metricList.arrangedSubviews.forEach { $0.removeFromSuperview() }
            orderedRows.forEach { metricList.addArrangedSubview($0) }
            if let focused, focused.isDescendant(of: metricList) {
                view.window?.makeFirstResponder(focused)
            }
        }
        for (metric, row) in rows {
            row.toggle.state = settings.enabled.contains(metric) ? .on : .off
            row.up.isEnabled = metric != settings.order.first
            row.down.isEnabled = metric != settings.order.last
        }
        presentation.selectedSegment = Presentation.allCases.firstIndex(of: settings.presentation) ?? 0
        errorLabel.stringValue = model.settingsError ?? ""
        errorLabel.isHidden = model.settingsError == nil
    }

    private func moveButton(_ metric: Metric, up: Bool) -> NSButton {
        let label = "Move \(metric.title) \(up ? "up" : "down")"
        let image = NSImage(systemSymbolName: up ? "chevron.up" : "chevron.down",
                            accessibilityDescription: label) ?? NSImage()
        let button = NSButton(image: image, target: self, action: #selector(moveMetric(_:)))
        button.identifier = NSUserInterfaceItemIdentifier(metric.rawValue)
        button.tag = up ? -1 : 1
        button.setAccessibilityLabel(label)
        button.toolTip = label
        return button
    }

    @objc private func toggleMetric(_ sender: NSButton) {
        guard let identifier = sender.identifier, let metric = Metric(rawValue: identifier.rawValue) else { return }
        model.changeSettings { $0.setEnabled(metric, sender.state == .on) }
    }

    @objc private func moveMetric(_ sender: NSButton) {
        guard let identifier = sender.identifier, let metric = Metric(rawValue: identifier.rawValue) else { return }
        model.changeSettings { $0.move(metric, by: sender.tag) }
    }

    @objc private func changePresentation(_ sender: NSSegmentedControl) {
        guard Presentation.allCases.indices.contains(sender.selectedSegment) else { return }
        model.changeSettings { $0.presentation = Presentation.allCases[sender.selectedSegment] }
    }
}
