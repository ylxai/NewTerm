//
//  ThemeManager.swift
//  NewTerm
//
//  Theme management with extended theme collection
//

import Foundation
import Combine

public class ThemeManager: ObservableObject {

	public static let shared = ThemeManager()

	@Published public var currentThemeName: String {
		didSet {
			UserDefaults.standard.set(currentThemeName, forKey: "enhancedThemeName")
			updateCurrentTheme()
		}
	}

	@Published public private(set) var currentTheme: EnhancedTheme

	@Published public var customThemes: [String: EnhancedTheme] = [] {
		didSet {
			saveCustomThemes()
		}
	}

	private var cancellables = Set<AnyCancellable>()

	private init() {
		let savedName = UserDefaults.standard.string(forKey: "enhancedThemeName") ?? "Basic (Dark)"
		self.currentThemeName = savedName
		self.currentTheme = ThemeCollection.allThemes()[savedName] ?? EnhancedTheme(
			name: savedName,
			background: "#1e1e1e",
			text: "#ffffff",
			boldText: "#ffffff",
			cursor: "#9d9d9d",
			isDark: true
		)
		loadCustomThemes()
	}

	// MARK: - Theme Access

	public var allThemes: [String: EnhancedTheme] {
		var themes = ThemeCollection.allThemes()
		themes.merge(customThemes) { _, new in new }
		return themes
	}

	public var themeNames: [String] {
		allThemes.keys.sorted()
	}

	public var darkThemes: [String: EnhancedTheme] {
		allThemes.filter { $0.value.isDark }
	}

	public var lightThemes: [String: EnhancedTheme] {
		allThemes.filter { !$0.value.isDark }
	}

	// MARK: - Theme Management

	private func updateCurrentTheme() {
		if let theme = allThemes[currentThemeName] {
			currentTheme = theme
		}
	}

	public func setTheme(_ name: String) {
		currentThemeName = name
	}

	// MARK: - Custom Themes

	public func saveCustomTheme(_ theme: EnhancedTheme) {
		customThemes[theme.name] = theme
		currentThemeName = theme.name
	}

	public func deleteCustomTheme(name: String) {
		customThemes.removeValue(forKey: name)
		if currentThemeName == name {
			currentThemeName = "Basic (Dark)"
		}
	}

	private func saveCustomThemes() {
		if let data = try? JSONEncoder().encode(customThemes) {
			UserDefaults.standard.set(data, forKey: "customThemes")
		}
	}

	private func loadCustomThemes() {
		if let data = UserDefaults.standard.data(forKey: "customThemes"),
			 let themes = try? JSONDecoder().decode([String: EnhancedTheme].self, from: data) {
			customThemes = themes
		}
	}

	// MARK: - Preview Helper

	public func previewColorMap(for themeName: String) -> ColorMap? {
		guard let theme = allThemes[themeName] else { return nil }
		return ColorMap(theme: theme.asAppTheme)
	}
}
