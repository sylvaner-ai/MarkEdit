//
//  AppearanceSettingsView.swift
//  MarkEditMac
//

import SwiftUI
import SettingsUI

@MainActor
struct AppearanceSettingsView: View {
  @State private var translucentBackground = AppPreferences.Design.translucentBackground
  @State private var transparency = AppPreferences.Design.transparency
  @State private var blur = AppPreferences.Design.blur
  @State private var lineLength = AppPreferences.Design.lineLength
  @State private var minimumMargin = AppPreferences.Design.minimumMargin
  @State private var autoHideTitleBar = AppPreferences.Design.autoHideTitleBar
  @State private var autoHideFooter = AppPreferences.Design.autoHideFooter

  var body: some View {
    SettingsForm {
      Section {
        VStack(alignment: .leading) {
          Toggle(Localized.Settings.translucentBackground, isOn: $translucentBackground)
            .onChange(of: translucentBackground) {
              AppPreferences.Design.translucentBackground = translucentBackground
            }

          Text(Localized.Settings.translucencyHint)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .formLabel(alignment: .top, Localized.Settings.background)

        percentSlider($transparency)
          .onChange(of: transparency) {
            AppPreferences.Design.transparency = transparency
          }
          .formLabel(Localized.Settings.transparency)

        percentSlider($blur)
          .onChange(of: blur) {
            AppPreferences.Design.blur = blur
          }
          .formLabel(Localized.Settings.blur)
      }

      Section {
        Picker(Localized.Settings.lineLength, selection: $lineLength) {
          ForEach(LineLength.allCases, id: \.self) { length in
            if length == .unlimited {
              Text(Localized.Settings.unlimited).tag(length)
            } else {
              Text(String(format: Localized.Settings.charactersFormat, length.rawValue)).tag(length)
            }
          }
        }
        .onChange(of: lineLength) {
          AppPreferences.Design.lineLength = lineLength
        }
        .formMenuPicker()

        HStack {
          Slider(value: $minimumMargin, in: 0...120, step: 4)
            .onChange(of: minimumMargin) {
              AppPreferences.Design.minimumMargin = minimumMargin
            }
            .frame(width: 180)

          Text("\(Int(minimumMargin)) px")
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .formLabel(Localized.Settings.minimumMargin)
      }

      Section {
        VStack(alignment: .leading) {
          Toggle(Localized.Settings.autoHideTitleBar, isOn: $autoHideTitleBar)
            .onChange(of: autoHideTitleBar) {
              AppPreferences.Design.autoHideTitleBar = autoHideTitleBar
            }

          Toggle(Localized.Settings.autoHideFooter, isOn: $autoHideFooter)
            .onChange(of: autoHideFooter) {
              AppPreferences.Design.autoHideFooter = autoHideFooter
            }

          Text(Localized.Settings.autoHideHint)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .formLabel(alignment: .top, Localized.Settings.autoHide)
      }
    }
  }

  private func percentSlider(_ value: Binding<Double>) -> some View {
    HStack {
      Slider(value: value, in: 0...1)
        .frame(width: 180)

      Text(value.wrappedValue, format: .percent.precision(.fractionLength(0)))
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }
    .disabled(!translucentBackground)
  }
}
