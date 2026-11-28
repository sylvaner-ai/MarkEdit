//
//  TextCounts.swift
//

import Foundation
import MarkEditKit

/**
 Lightweight counters, computed the same way as the statistics popover.
 */
public struct TextCounts: Sendable, Equatable {
  public let words: Int
  public let characters: Int

  public init(content: ReadableContent) {
    self.words = Tokenizer.count(text: content.trimmedText, unit: .word)
    self.characters = content.sourceText.count
  }
}
