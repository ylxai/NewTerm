//
//  CustomThemeCreatorView.swift
//  NewTerm
//
//  Create custom terminal themes
//

import SwiftUI
import NewTermCommon

struct CustomThemeCreatorView: View {

	@StateObject private var themeManager = ThemeManager.shared
	@Environment(\.dismiss) private var dismiss

	@State private var themeName = "My Theme"
	@State private var background = "#1e1e1e"
	@State private var text = "#ffffff"
	@State private var boldText = "#ffffff"
	@State private var cursor = "#9d9d9d"
	@State private var selection = "#264f78"
	@State private var isDark = true
	@State private var showingColorPicker = false
	@State private var editingColor: EditingColor = .background

	enum EditingColor: String {
		case background, text, boldText, cursor, selection
	}

	var body: some View {
		NavigationStack {
			Form {
				// Preview
				Section {
					previewCard
				}

				// Name
				Section("Theme Name") {
					TextField("Theme Name", text: $themeName)
				}

				// Colors
				Section("Colors") {
					colorRow(label: "Background", color: $background, editTarget: .background)
					colorRow(label: "Text", color: $text, editTarget: .text)
					colorRow(label: "Bold Text", color: $boldText, editTarget: .boldText)
					colorRow(label: "Cursor", color: $cursor, editTarget: .cursor)
					colorRow(label: "Selection", color: $selection, editTarget: .selection)
				}

				Section("Appearance") {
					Toggle("Dark Theme", isOn: $isDark)
				}

				// Preset Colors
				Section("Quick Colors") {
					ScrollView(.horizontal, showsIndicators: false) {
						HStack(spacing: 8) {
							ForEach(presetColors, id: \.self) { color in
								Button {
									applyPresetColor(color)
								} label: {
									Text(color.hex)
										.font(.caption2.monospaced())
										.padding(6)
										.background(Color(UIColor(propertyListValue: color.hex) ?? .gray))
										.foregroundColor(.white)
										.cornerRadius(6)
								}
							}
						}
					}
				}
			}
			.navigationTitle("Create Theme")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Cancel") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Button("Save") {
						saveTheme()
					}
					.disabled(themeName.trimmingCharacters(in: .whitespaces).isEmpty)
				}
			}
		}
	}

	// MARK: - Preview Card

	private var previewCard: some View {
		VStack(alignment: .leading, spacing: 4) {
			HStack(spacing: 4) {
				Text("$")
					.foregroundColor(Color(UIColor(propertyListValue: text) ?? .white))
				Text("echo \"Hello World\"")
					.foregroundColor(Color(UIColor(propertyListValue: boldText) ?? .white))
			}
			.font(.system(.caption, design: .monospaced))

			Text("Hello World")
				.foregroundColor(Color(UIColor(propertyListValue: text) ?? .white))
				.font(.system(.caption2, design: .monospaced))

			HStack(spacing: 4) {
				Text(">$")
					.foregroundColor(Color(UIColor(propertyListValue: cursor) ?? .white))
			}
		}
		.padding(12)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color(UIColor(propertyListValue: background) ?? .black))
		.cornerRadius(8)
	}

	// MARK: - Color Row

	private func colorRow(label: String, color: Binding<String>, editTarget: EditingColor) -> some View {
		Button {
			editingColor = editTarget
			showingColorPicker = true
		} label: {
			HStack {
				Text(label)
					.foregroundColor(.primary)
				Spacer()
			 RoundedRectangle(cornerRadius: 4)
					.fill(Color(UIColor(propertyListValue: color.wrappedValue) ?? .gray))
					.frame(width: 24, height: 24)
				Text(color.wrappedValue)
					.font(.caption.monospaced())
					.foregroundColor(.secondary)
			}
		}
	}

	// MARK: - Preset Colors

	private let presetColors: [(name: String, hex: String)] = [
		("Black", "#000000"),
		("Dark Gray", "#333333"),
		("Gray", "#666666"),
		("Light Gray", "#999999"),
		("White", "#ffffff"),
		("Red", "#ff5555"),
		("Green", "#50fa7b"),
		("Yellow", "#f1fa8c"),
		("Blue", "#61afef"),
		("Purple", "#c678dd"),
		("Cyan", "#56b6c2"),
		("Orange", "#ff92df")
	]

	// MARK: - Actions

	private func applyPresetColor(_ preset: (name: String, hex: String)) {
		switch editingColor {
		case .background: background = preset.hex
		case .text: text = preset.hex
		case .boldText: boldText = preset.hex
		case .cursor: cursor = preset.hex
		case .selection: selection = preset.hex
		}
	}

	private func saveTheme() {
		let theme = EnhancedTheme(
			name: themeName.trimmingCharacters(in: .whitespaces),
			background: background,
			text: text,
			boldText: boldText,
			cursor: cursor,
			selection: selection,
			isDark: isDark
		)
		themeManager.saveCustomTheme(theme)
		dismiss()
	}
}

// MARK: - Preview

struct CustomThemeCreatorView_Previews: PreviewProvider {
	static var previews: some View {
		CustomThemeCreatorView()
	}
}
