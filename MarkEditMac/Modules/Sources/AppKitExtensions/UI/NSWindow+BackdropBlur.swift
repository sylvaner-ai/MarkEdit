//
//  NSWindow+BackdropBlur.swift
//

import AppKit

public extension NSWindow {
  /// Blurs what's behind the transparent areas of the window, a radius of 0 removes the effect.
  ///
  /// `NSVisualEffectView` always adds its own opaque-looking tint, which prevents going fully
  /// transparent. This relies on a private window server function and safely no-ops without it.
  func setBackdropBlurRadius(_ radius: Int) {
    guard windowNumber > 0, let functions = BackdropBlur.functions else {
      return
    }

    _ = functions.setRadius(functions.mainConnection(), windowNumber, Int32(max(radius, 0)))
  }
}

// MARK: - Private

@MainActor
private enum BackdropBlur {
  typealias MainConnection = @convention(c) () -> UInt32
  typealias SetRadius = @convention(c) (UInt32, Int, Int32) -> Int32

  static let functions: (mainConnection: MainConnection, setRadius: SetRadius)? = {
    // RTLD_DEFAULT, search all loaded images
    let handle = UnsafeMutableRawPointer(bitPattern: -2)
    guard let mainConnection = dlsym(handle, "CGSMainConnectionID"),
          let setRadius = dlsym(handle, "CGSSetWindowBackgroundBlurRadius") else {
      NSLog("Window backdrop blur is not available on this system")
      return nil
    }

    return (
      unsafeBitCast(mainConnection, to: MainConnection.self),
      unsafeBitCast(setRadius, to: SetRadius.self)
    )
  }()
}
