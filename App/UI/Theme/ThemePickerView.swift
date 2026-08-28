//
//  ThemePickerView.swift
//  NewTerm
//
//  Visual theme picker with preview
//

import SwiftUI
import NewTermCommon

struct ThemePickerView: View {

	@StateObject private var themeManager = ThemeManager.shared
	@State private var selectedTheme: String = ""
	@State private var showingCustomCreator = false
	@Environment(\.dismiss) private var dismiss

	let columns = [
		GridItem(.adaptive(minimum: 140), spacing: 12)
	]

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: 24) {
					// Current Theme
					currentThemeSection

					// Dark Themes
					themeSection(
						title: "Dark Themes",
						themes: themeManager.darkThemes
					)

					// Light Themes
					themeSection(
						title: "Light Themes",
						themes: themeManager.lightThemes
					)

					// Custom Themes
					if !themeManager.customThemes.isEmpty {
						themeSection(
							title: "Custom Themes",
							themes: themeManager.customThemes
						)
					}
				}
				.padding()
			}
			.navigationTitle("Themes")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Button {
						showingCustomCreator = true
					} label: {
						Image(systemName: "plus")
					}
				}
			}
			.sheet(isPresented: $showingCustomCreator) {
				CustomThemeCreatorView()
			}
			.onAppear {
				selectedTheme = themeManager.currentThemeName
			}
		}
	}

	// MARK: - Current Theme Section

	private var currentThemeSection: some View {
		VStack(alignment: .leading, spacing: 8) {
			Text("Current Theme")
				.font(.headline)

			ThemePreviewCard(
				theme: themeManager.currentTheme,
				isSelected: true
			)
		}
	}

	// MARK: - Theme Section

	private func themeSection(title: String, themes: [String: EnhancedTheme]) -> some View {
		VStack(alignment: .leading, spacing: 8) {
			Text(title)
				.font(.headline)

			LazyVGrid(columns: columns, spacing: 12) {
				ForEach(themes.sorted(by: { $0.key < $1.key }), id: \.key) { name, theme in
					ThemePreviewCard(
						theme: theme,
						isSelected: name == selectedTheme
					)
					.onTapGesture {
						selectTheme(name)
					}
				}
			}
		}
	}

	// MARK: - Actions

	private func selectTheme(_ name: String) {
		withAnimation(.easeInOut(duration: 0.2)) {
			selectedTheme = name
			themeManager.setTheme(name)
		}
	}
}

// MARK: - Theme Preview Card

struct ThemePreviewCard: View {
	let theme: EnhancedTheme
	let isSelected: Bool

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			// Terminal preview
			VStack(alignment: .leading, spacing: 2) {
				// Fake terminal content
				HStack(spacing: 4) {
					Text("$")
						.foregroundColor(Color(UIColor(propertyListValue: theme.text) ?? .white))
					Text("ls -la")
						.foregroundColor(Color(UIColor(propertyListValue: theme.boldText) ?? .white))
				}
				.font(.system(.caption, design: .monospaced))

				Text("drwxr-xr-x  5 user  staff  160 Jan 1 00:00 .")
					.foregroundColor(Color(UIColor(propertyListValue: theme.text) ?? .white))
					.font(.system(.caption2, design: .monospaced))

				HStack(spacing: 4) {
					Text(">$")
						.foregroundColor(Color(UIColor(propertyListValue: theme.cursor) ?? .white))
						.blinking()
				}
			}
			.padding(8)
			.frame(maxWidth: .infinity, alignment: .leading)
			.background(Color(UIColor(propertyListValue: theme.background) ?? .black))

			// Theme name
			HStack {
				Text(theme.name)
					.font(.caption)
					.foregroundColor(.primary)
					.lineLimit(1)

				Spacer()

				if isSelected {
					Image(systemName: "checkmark.circle.fill")
						.foregroundColor(.blue)
						.font(.caption)
				}
			}
			.padding(.horizontal, 8)
			.padding(.vertical, 6)
			.background(Color(.systemBackground))
		}
		.clipShape(RoundedRectangle(cornerRadius: 8))
		.overlay(
			RoundedRectangle(cornerRadius: 8)
				.stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
		)
		.shadow(color: .black.opacity(0.1), radius: 2, y: 1)
	}
}

// MARK: - Blinking Cursor Modifier

struct BlinkingModifier: ViewModifier {
	@State private var isOn = true

	func body(content: Content) -> some View {
		content
			.opacity(isOn ? 1 : 0)
			.onAppear {
				withAnimation(.easeInOut(duration: 0.5).repeatForever()) {
					isOn.toggle()
				}
			}
	}
}

extension View {
	func blinking() -> some View {
		modifier(BlinkingModifier())
	}
}

// MARK: - Preview

struct ThemePickerView_Previews: PreviewProvider {
	static var previews: some View {
		ThemePickerView()
	}
}
