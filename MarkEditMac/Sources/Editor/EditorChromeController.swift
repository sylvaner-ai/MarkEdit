//
//  EditorChromeController.swift
//  MarkEditMac
//

import AppKit
import AppKitExtensions

/**
 Reveals the title bar and the footer when the pointer gets close to them.
 */
@MainActor
final class EditorChromeController: NSResponder {
  private enum Constants {
    static let minimumZoneHeight: Double = 40
    static let hideDelay: Duration = .milliseconds(600)
    static let animationDuration: TimeInterval = 0.2
  }

  fileprivate enum Edge {
    case top
    case bottom
  }

  private weak var editor: EditorViewController?
  private(set) var isTitleBarRevealed = true
  private(set) var isFooterRevealed = true
  private var hideTasks = [Edge: Task<Void, Never>]()
  private var menuTrackingDepth = 0
  private weak var trackedView: NSView?

  init(editor: EditorViewController) {
    self.editor = editor
    super.init()

    let center = NotificationCenter.default
    center.addObserver(self, selector: #selector(menuDidBeginTracking), name: NSMenu.didBeginTrackingNotification, object: nil)
    center.addObserver(self, selector: #selector(menuDidEndTracking), name: NSMenu.didEndTrackingNotification, object: nil)
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func mouseEntered(with event: NSEvent) {
    pointerDidMove(to: event.locationInWindow)
  }

  override func mouseMoved(with event: NSEvent) {
    pointerDidMove(to: event.locationInWindow)
  }

  override func mouseExited(with event: NSEvent) {
    scheduleHide(.top)
    scheduleHide(.bottom)
  }

  /// Applies the preferences and the current pointer location, without animation.
  func reset() {
    trackPointer()
    hideTasks.values.forEach { $0.cancel() }
    hideTasks.removeAll()

    setRevealed(!shouldAutoHide(.top) || isPointerInZone(.top), edge: .top, animated: false)
    setRevealed(!shouldAutoHide(.bottom) || isPointerInZone(.bottom), edge: .bottom, animated: false)
  }

  /// The title bar moves to another window in full screen, restore it before the transition.
  func prepareForFullScreen() {
    hideTasks[.top]?.cancel()
    isTitleBarRevealed = true
    editor?.view.window?.titlebarRootView?.alphaValue = 1
    editor?.titleBarVisibilityDidChange(animated: false)
  }

  /// Shows or hides the footer according to the preferences and the current state.
  func applyFooter(animated: Bool) {
    guard let editor else {
      return
    }

    let footer = editor.statusView
    let isEnabled = AppPreferences.Editor.showSelectionStatus
    let isVisible = isFooterVisible

    if isVisible {
      footer.isHidden = false
      editor.updateFooterCounts(immediately: true)
    }

    let completion: @MainActor @Sendable () -> Void = { [weak self, weak footer] in
      // A hidden view doesn't intercept clicks
      guard let self, let footer else {
        return
      }

      footer.isHidden = !self.isFooterVisible
    }

    animate(
      animated && isEnabled,
      changes: { footer.animator().alphaValue = isVisible ? 1 : 0 },
      completion: completion
    )
  }
}

// MARK: - Private

private extension EditorChromeController {
  var isFooterVisible: Bool {
    AppPreferences.Editor.showSelectionStatus && isFooterRevealed
  }

  var isFullScreen: Bool {
    editor?.view.window?.isFullScreen ?? false
  }

  /// Tracks the whole window frame, the title bar swallows events meant for the content below it.
  func trackPointer() {
    guard let frameView = editor?.view.window?.contentView?.superview, frameView !== trackedView else {
      return
    }

    if let trackedView {
      trackedView.trackingAreas.filter { $0.owner === self }.forEach(trackedView.removeTrackingArea)
    }

    trackedView = frameView
    frameView.addTrackingArea(NSTrackingArea(
      rect: .zero,
      options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
      owner: self
    ))
  }

  func shouldAutoHide(_ edge: Edge) -> Bool {
    // Hidden controls can't be discovered with VoiceOver
    guard !NSWorkspace.shared.isVoiceOverEnabled else {
      return false
    }

    switch edge {
    // In full screen, the system hides the title bar by itself
    case .top: return AppPreferences.Design.autoHideTitleBar && !isFullScreen
    case .bottom: return AppPreferences.Design.autoHideFooter
    }
  }

  func isPointerInZone(_ edge: Edge) -> Bool {
    guard let window = editor?.view.window, window.frame.contains(NSEvent.mouseLocation) else {
      return false
    }

    return isLocation(window.mouseLocationOutsideOfEventStream, inZone: edge)
  }

  func isLocation(_ location: CGPoint, inZone edge: Edge) -> Bool {
    guard let view = editor?.view else {
      return false
    }

    let point = view.convert(location, from: nil)
    guard view.bounds.contains(point) else {
      return false
    }

    switch edge {
    case .top:
      let height = max(view.safeAreaInsets.top, Constants.minimumZoneHeight)
      return point.y >= view.bounds.height - height
    case .bottom:
      let offset = editor?.bottomPanelHeight ?? 0
      return point.y <= offset + Constants.minimumZoneHeight
    }
  }

  func pointerDidMove(to location: CGPoint) {
    for edge in [Edge.top, Edge.bottom] {
      if isLocation(location, inZone: edge) {
        hideTasks[edge]?.cancel()
        hideTasks[edge] = nil
        setRevealed(true, edge: edge, animated: true)
      } else {
        scheduleHide(edge)
      }
    }
  }

  func scheduleHide(_ edge: Edge) {
    let isRevealed = edge == .top ? isTitleBarRevealed : isFooterRevealed
    // Cheapest checks first, this runs on every pointer move
    guard hideTasks[edge] == nil, isRevealed, shouldAutoHide(edge) else {
      return
    }

    hideTasks[edge] = Task { [weak self] in
      try? await Task.sleep(for: Constants.hideDelay)
      guard let self, !Task.isCancelled else {
        return
      }

      self.hideTasks[edge] = nil

      // Try again later while the user is still interacting with it
      if self.isPointerInZone(edge) {
        return
      }

      if self.isInteracting(with: edge) {
        return self.scheduleHide(edge)
      }

      self.setRevealed(!self.shouldAutoHide(edge), edge: edge, animated: true)
    }
  }

  func isInteracting(with edge: Edge) -> Bool {
    guard edge == .top, let window = editor?.view.window else {
      return false
    }

    if menuTrackingDepth > 0 || window.attachedSheet != nil || editor?.presentedPopover?.isShown == true {
      return true
    }

    // Popovers anchored to the title bar, such as renaming the document
    return window.childWindows?.contains {
      $0.isVisible && $0.className.contains("Popover")
    } ?? false
  }

  func setRevealed(_ revealed: Bool, edge: Edge, animated: Bool) {
    switch edge {
    case .top:
      let changed = isTitleBarRevealed != revealed
      isTitleBarRevealed = revealed

      if changed || !animated {
        applyTitleBar(animated: animated)
      }
    case .bottom:
      let changed = isFooterRevealed != revealed
      isFooterRevealed = revealed

      if changed || !animated {
        applyFooter(animated: animated)
      }
    }
  }

  func applyTitleBar(animated: Bool) {
    guard let editor, let titleBar = editor.view.window?.titlebarRootView else {
      return
    }

    animate(animated) {
      titleBar.animator().alphaValue = isTitleBarRevealed ? 1 : 0
    }

    editor.titleBarVisibilityDidChange(animated: animated)
  }

  func animate(_ animated: Bool, changes: () -> Void, completion: (@MainActor @Sendable () -> Void)? = nil) {
    NSAnimationContext.runAnimationGroup({ context in
      context.duration = animated && !AppDesign.reduceMotion ? Constants.animationDuration : 0
      changes()
    }, completionHandler: {
      MainActor.assumeIsolated {
        completion?()
      }
    })
  }

  @objc func menuDidBeginTracking() {
    menuTrackingDepth += 1
  }

  @objc func menuDidEndTracking() {
    menuTrackingDepth = max(0, menuTrackingDepth - 1)
  }
}
