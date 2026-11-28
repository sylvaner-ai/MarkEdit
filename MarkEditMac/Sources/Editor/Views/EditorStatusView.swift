//
//  EditorStatusView.swift
//  MarkEditMac
//
//  Created by cyan on 1/16/23.
//

import AppKit
import AppKitExtensions
import SharedUI
import MarkEditKit
import Statistics

/**
 Footer showing the number of words and characters, and the current line and column.
 */
final class EditorStatusView: NSView, BackgroundTheming {
  static let preferredHeight: Double = 28

  private let materialView = MaterialView()
  private let dividerView = DividerView(hairlineWidth: true)
  private let countsLabel = NSTextField(labelWithString: "")
  private let positionButton = NSButton(title: "", target: nil, action: nil)

  init(handler: @escaping () -> Void) {
    super.init(frame: .zero)
    materialView.material = .titlebar

    countsLabel.font = Constants.font
    countsLabel.textColor = .secondaryLabelColor
    countsLabel.lineBreakMode = .byTruncatingTail
    countsLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

    positionButton.isBordered = false
    positionButton.font = Constants.font
    positionButton.contentTintColor = .secondaryLabelColor
    positionButton.toolTip = Localized.Document.gotoLineLabel
    positionButton.addAction(handler)

    for subview in [materialView, countsLabel, positionButton, dividerView] {
      addSubview(subview)
    }

    countsLabel.translatesAutoresizingMaskIntoConstraints = false
    positionButton.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      countsLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Constants.padding),
      countsLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
      countsLabel.trailingAnchor.constraint(lessThanOrEqualTo: positionButton.leadingAnchor, constant: -8),
      positionButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Constants.padding),
      positionButton.centerYAnchor.constraint(equalTo: centerYAnchor),
    ])
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layout() {
    super.layout()
    materialView.frame = bounds
    dividerView.frame = CGRect(
      x: 0,
      y: bounds.height - dividerView.length,
      width: bounds.width,
      height: dividerView.length
    )
  }

  override func resetCursorRects() {
    addCursorRect(bounds, cursor: .arrow)
  }

  func setBackgroundColor(_ color: NSColor) {
    materialView.tintColor = color.withAlphaComponent(0.85)
  }

  func updateLineColumn(_ info: LineColumnInfo) {
    // The label stays valid while counters are being computed
    positionButton.title = Localized.Footer.position(
      line: info.lineNumber,
      column: info.columnText.count + 1
    )
  }

  func updateCounts(_ counts: TextCounts, isSelection: Bool) {
    let text = [
      Localized.Footer.words(counts.words),
      Localized.Footer.characters(counts.characters),
    ].joined(separator: "  ·  ")

    countsLabel.stringValue = isSelection ? Localized.Footer.selected(text) : text
  }
}

// MARK: - Private

@MainActor
private enum Constants {
  static let font: NSFont = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
  static let padding: Double = 16
}
