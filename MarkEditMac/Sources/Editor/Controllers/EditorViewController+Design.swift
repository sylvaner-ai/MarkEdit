//
//  EditorViewController+Design.swift
//  MarkEditMac
//

import AppKit
import AppKitExtensions
import MarkEditKit
import Statistics

extension EditorViewController {
  var isTranslucent: Bool {
    let isFullScreen = view.window?.styleMask.contains(.fullScreen) ?? false
    return AppPreferences.Design.translucentBackground && !AppDesign.reduceTransparency && !isFullScreen
  }

  func updateDesign() {
    updateWindowColors(.current)
    chrome.reset()
  }

  func updatePageLayout() {
    bridge.config.setPageLayout(
      lineLength: AppPreferences.Design.lineLength.rawValue,
      minimumMargin: AppPreferences.Design.minimumMargin
    )
  }

  /// Colors of the window backdrop, used instead of the opaque background when translucent.
  func updateBackdrop(color: NSColor) {
    let translucent = isTranslucent

    // 0.95 is almost opaque, 0.2 is very translucent
    let intensity = min(max(AppPreferences.Design.translucencyIntensity, 0), 1)
    backdropView.tintColor = color.withAlphaComponent(0.95 - 0.75 * intensity).resolvedColor()
    backdropView.isHidden = !translucent
    modernBackgroundView.isHidden = translucent
    view.window?.isOpaque = !translucent

    if translucent {
      view.window?.backgroundColor = .clear
      view.window?.titlebarView?.layerBackgroundColor = .clear
    }

    if hasFinishedLoading {
      bridge.config.setTranslucentBackground(enabled: translucent)
    }
  }

  func titleBarVisibilityDidChange(animated: Bool) {
    let alpha = chrome.isTitleBarRevealed ? 1.0 : 0.0
    (animated ? modernEffectView.animator() : modernEffectView).alphaValue = alpha
  }

  /// Counting walks the whole document, only do it while the footer is visible.
  func updateFooterCounts(immediately: Bool = false) {
    footerTask?.cancel()

    guard hasFinishedLoading, AppPreferences.Editor.showSelectionStatus, chrome.isFooterRevealed else {
      return
    }

    footerTask = Task { [weak self] in
      if !immediately {
        try? await Task.sleep(for: .milliseconds(500))
      }

      guard !Task.isCancelled, let content = try? await self?.bridge.core.getReadableContentPair() else {
        return
      }

      let selection = content.selection.flatMap { $0.sourceText.isEmpty ? nil : $0 }
      let target = selection ?? content.fullText
      let counts = await Task.detached(priority: .userInitiated) {
        TextCounts(content: target)
      }.value

      guard !Task.isCancelled else {
        return
      }

      self?.statusView.updateCounts(counts, isSelection: selection != nil)
    }
  }
}
