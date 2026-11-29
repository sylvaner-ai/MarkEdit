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
    let isFullScreen = view.window?.isFullScreen ?? false
    return AppPreferences.Design.translucentBackground && !AppDesign.reduceTransparency && !isFullScreen
  }

  /// False until the editor builds its own view hierarchy, e.g., while preloading.
  var hasDesignViews: Bool {
    backdropView.superview != nil
  }

  func updateDesign() {
    guard hasDesignViews else {
      return
    }

    updateWindowColors(.current)
    chrome.reset()
  }

  func updatePageLayout() {
    bridge.config.setPageLayout(
      lineLength: AppPreferences.Design.lineLength.rawValue,
      minimumMargin: AppPreferences.Design.minimumMargin
    )
  }

  /// Applies the backdrop again with the current color.
  func updateBackdrop() {
    updateBackdrop(color: webBackgroundColor ?? AppTheme.current.windowBackground)
  }

  /// Tint and blur of the window backdrop, used instead of the opaque background when translucent.
  func updateBackdrop(color: NSColor) {
    guard hasDesignViews else {
      return
    }

    let translucent = isTranslucent

    // Keep a trace of color even when fully transparent, so the window stays a solid target
    let transparency = min(max(AppPreferences.Design.transparency, 0), 1)
    let opacity = max(1 - transparency, 0.005)
    backdropView.layerBackgroundColor = color.withAlphaComponent(opacity).resolvedColor()
    backdropView.isHidden = !translucent
    blurView.isHidden = !translucent
    modernBackgroundView.isHidden = translucent
    view.window?.isOpaque = !translucent

    // Without this, the space left by a hidden title bar is not painted
    let fullHeight = AppPreferences.Design.autoHideTitleBar
    let active = fullHeight ? backgroundFullHeight : backgroundBelowTitleBar
    if !active.isActive {
      NSLayoutConstraint.deactivate([fullHeight ? backgroundBelowTitleBar : backgroundFullHeight])
      active.isActive = true
    }

    if translucent {
      view.window?.backgroundColor = .clear
      view.window?.titlebarView?.layerBackgroundColor = .clear

      // Without an explicit value, clicks go through transparent areas
      view.window?.ignoresMouseEvents = false
    }

    let blur = min(max(AppPreferences.Design.blur, 0), 1)
    blurView.radius = translucent ? blur * Constants.maximumBlurRadius : 0
    view.window?.invalidateShadow()

    if hasFinishedLoading {
      bridge.config.setTranslucentBackground(enabled: translucent)
    }
  }

  func titleBarVisibilityDidChange(animated: Bool) {
    let alpha = chrome.isTitleBarRevealed ? 1.0 : 0.0
    modernEffectView.update(animated).alphaValue = alpha
    updatePanelDivider(animated: animated)
  }

  /// The divider under the title bar goes away with it, unless it also borders the find panel.
  func updatePanelDivider(animated: Bool) {
    let visible = chrome.isTitleBarRevealed || findPanel.mode != .hidden
    panelDivider.update(animated).alphaValue = visible ? AppDesign.dividerAlpha : 0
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

      // A newer request may have been made while waiting for the content
      guard !Task.isCancelled else {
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

// MARK: - Private

private enum Constants {
  static let maximumBlurRadius: Double = 100
}
