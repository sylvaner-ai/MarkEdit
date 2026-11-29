//
//  BackdropBlurView.swift
//

import AppKit

/**
 Blurs what's behind a non-opaque window, clipped like any other content, rounded corners included.

 `NSVisualEffectView` always adds its own opaque-looking tint, which prevents going fully
 transparent. This relies on private Core Animation classes and safely shows nothing without them.
 */
public final class BackdropBlurView: NSView {
  /// A radius of 0 removes the effect.
  public var radius: Double = 0 {
    didSet {
      updateFilter()
    }
  }

  override public init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    layerUsesCoreImageFilters = true
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override public func makeBackingLayer() -> CALayer {
    guard let layerClass = NSClassFromString("CABackdropLayer") as? CALayer.Type else {
      NSLog("Window backdrop blur is not available on this system")
      return CALayer()
    }

    let layer = layerClass.init()
    layer.setValue(true, forKey: "windowServerAware")
    return layer
  }

  override public func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    updateFilter()
  }

  /// Clicks go to the views above or below.
  override public func hitTest(_ point: NSPoint) -> NSView? {
    nil
  }
}

// MARK: - Private

private extension BackdropBlurView {
  func updateFilter() {
    let selector = NSSelectorFromString("filterWithType:")
    guard radius > 0,
          let filterClass = NSClassFromString("CAFilter") as? NSObject.Type,
          filterClass.responds(to: selector),
          let filter = filterClass.perform(selector, with: "gaussianBlur")?.takeUnretainedValue() as? NSObject else {
      layer?.filters = nil
      return
    }

    filter.setValue(radius, forKey: "inputRadius")

    // Without this, the edges fade out
    filter.setValue(true, forKey: "inputNormalizeEdges")
    layer?.filters = [filter]
  }
}
