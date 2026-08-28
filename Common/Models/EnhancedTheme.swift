//
//  EnhancedTheme.swift
//  NewTerm
//
//  Enhanced theme system with more themes and customization
//

import Foundation
import UIKit

// MARK: - Enhanced Theme Definition

public struct EnhancedTheme: Codable, Identifiable, Hashable {
	public let id: UUID
	public var name: String
	public var background: String
	public var text: String
	public var boldText: String
	public var cursor: String
	public var selection: String?
	public var colorTable: [String]?
	public var isDark: Bool
	public var backgroundImage: String?
	public var backgroundOpacity: Double

	public init(
		name: String,
		background: String,
		text: String,
		boldText: String,
		cursor: String,
		selection: String? = nil,
		colorTable: [String]? = nil,
		isDark: Bool,
		backgroundImage: String? = nil,
		backgroundOpacity: Double = 1.0
	) {
		self.id = UUID()
		self.name = name
		self.background = background
		self.text = text
		self.boldText = boldText
		self.cursor = cursor
		self.selection = selection
		self.colorTable = colorTable
		self.isDark = isDark
		self.backgroundImage = backgroundImage
		self.backgroundOpacity = backgroundOpacity
	}

	// Convert to AppTheme for compatibility
	public var asAppTheme: AppTheme {
		AppTheme(
			background: background,
			text: text,
			boldText: boldText,
			cursor: cursor,
			colorTable: colorTable,
			isDark: isDark
		)
	}
}

// MARK: - Extended Theme Collection

public struct ThemeCollection {

	public static let extendedThemes: [String: EnhancedTheme] = [
		// Modern Themes
		"Dracula": EnhancedTheme(
			name: "Dracula",
			background: "#282a36",
			text: "#f8f8f2",
			boldText: "#ff79c6",
			cursor: "#f8f8f2",
			selection: "#44475a",
			colorTable: [
				"#21222c", "#ff5555", "#50fa7b", "#f1fa8c",
				"#bd93f9", "#ff79c6", "#8be9fd", "#f8f8f2",
				"#6272a4", "#ff6e6e", "#69ff94", "#ffffa5",
				"#d6acff", "#ff92df", "#a4ffff", "#ffffff"
			],
			isDark: true
		),

		"Nord": EnhancedTheme(
			name: "Nord",
			background: "#2e3440",
			text: "#d8dee9",
			boldText: "#88c0d0",
			cursor: "#d8dee9",
			selection: "#434c5e",
			colorTable: [
				"#3b4252", "#bf616a", "#a3be8c", "#ebcb8b",
				"#81a1c1", "#b48ead", "#88c0d0", "#e5e9f0",
				"#4c566a", "#bf616a", "#a3be8c", "#ebcb8b",
				"#81a1c1", "#b48ead", "#8fbcbb", "#eceff4"
			],
			isDark: true
		),

		"Gruvbox Dark": EnhancedTheme(
			name: "Gruvbox Dark",
			background: "#282828",
			text: "#ebdbb2",
			boldText: "#fabd2f",
			cursor: "#ebdbb2",
			selection: "#504945",
			colorTable: [
				"#282828", "#cc241d", "#98971a", "#d79921",
				"#458588", "#b16286", "#689d6a", "#a89984",
				"#928374", "#fb4934", "#b8bb26", "#fabd2f",
				"#83a598", "#d3869b", "#8ec07c", "#ebdbb2"
			],
			isDark: true
		),

		"Catppuccin Mocha": EnhancedTheme(
			name: "Catppuccin Mocha",
			background: "#1e1e2e",
			text: "#cdd6f4",
			boldText: "#f5c2e7",
			cursor: "#f5e0dc",
			selection: "#45475a",
			colorTable: [
				"#45475a", "#f38ba8", "#a6e3a1", "#f9e2af",
				"#89b4fa", "#cba6f7", "#94e2d5", "#bac2de",
				"#585b70", "#f38ba8", "#a6e3a1", "#f9e2af",
				"#89b4fa", "#cba6f7", "#94e2d5", "#a6adc8"
			],
			isDark: true
		),

		"One Dark": EnhancedTheme(
			name: "One Dark",
			background: "#282c34",
			text: "#abb2bf",
			boldText: "#61afef",
			cursor: "#528bff",
			selection: "#3e4451",
			colorTable: [
				"#1e2127", "#e06c75", "#98c379", "#e5c07b",
				"#61afef", "#c678dd", "#56b6c2", "#abb2bf",
				"#5c6370", "#e06c75", "#98c379", "#e5c07b",
				"#61afef", "#c678dd", "#56b6c2", "#ffffff"
			],
			isDark: true
		),

		"Tokyo Night": EnhancedTheme(
			name: "Tokyo Night",
			background: "#1a1b26",
			text: "#a9b1d6",
			boldText: "#7aa2f7",
			cursor: "#c0caf5",
			selection: "#33467c",
			colorTable: [
				"#15161e", "#f7768e", "#9ece6a", "#e0af68",
				"#7aa2f7", "#bb9af7", "#7dcfff", "#a9b1d6",
				"#414868", "#f7768e", "#9ece6a", "#e0af68",
				"#7aa2f7", "#bb9af7", "#7dcfff", "#c0caf5"
			],
			isDark: true
		),

		"Solarized Dark": EnhancedTheme(
			name: "Solarized Dark",
			background: "#002b36",
			text: "#839496",
			boldText: "#93a1a1",
			cursor: "#839496",
			selection: "#073642",
			colorTable: [
				"#073642", "#dc322f", "#859900", "#b58900",
				"#268bd2", "#d33682", "#2aa198", "#eee8d5",
				"#002b36", "#cb4b16", "#586e75", "#657b83",
				"#839496", "#6c71c4", "#93a1a1", "#fdf6e3"
			],
			isDark: true
		),

		"Monokai Pro": EnhancedTheme(
			name: "Monokai Pro",
			background: "#2d2a2e",
			text: "#fcfcfa",
			boldText: "#ffd866",
			cursor: "#fcfcfa",
			selection: "#403e41",
			colorTable: [
				"#403e41", "#ff6188", "#a9dc76", "#ffd866",
				"#78dce8", "#ab9df2", "#a9dc76", "#fcfcfa",
				"#727072", "#ff6188", "#a9dc76", "#ffd866",
				"#78dce8", "#ab9df2", "#a9dc76", "#fcfcfa"
			],
			isDark: true
		),

		"Light - GitHub": EnhancedTheme(
			name: "Light - GitHub",
			background: "#ffffff",
			text: "#24292e",
			boldText: "#005cc5",
			cursor: "#044289",
			selection: "#c8e1ff",
			isDark: false
		),

		"Light - Xcode": EnhancedTheme(
			name: "Light - Xcode",
			background: "#ffffff",
			text: "#000000",
			boldText: "#000000",
			cursor: "#7f7f7f",
			selection: "#b4d8ff",
			isDark: false
		),

		"Matrix": EnhancedTheme(
			name: "Matrix",
			background: "#000000",
			text: "#00ff41",
			boldText: "#00ff41",
			cursor: "#00ff41",
			selection: "#003300",
			isDark: true
		),

		"Retro CRT": EnhancedTheme(
			name: "Retro CRT",
			background: "#0a0a0a",
			text: "#33ff33",
			boldText: "#66ff66",
			cursor: "#33ff33",
			selection: "#1a331a",
			isDark: true
		),

		"OLED Black": EnhancedTheme(
			name: "OLED Black",
			background: "#000000",
			text: "#f5f5f5",
			boldText: "#ffffff",
			cursor: "#f5f5f5",
			selection: "#1a1a1a",
			isDark: true
		),

		"Windows Terminal": EnhancedTheme(
			name: "Windows Terminal",
			background: "#0c0c0c",
			text: "#cccccc",
			boldText: "#ffffff",
			cursor: "#ffffff",
			selection: "#264f78",
			colorTable: [
				"#0c0c0c", "#c50f1f", "#13a10e", "#c19c00",
				"#0037da", "#881798", "#3a96dd", "#cccccc",
				"#767676", "#e74856", "#16c60c", "#f9f1a5",
				"#3b78ff", "#b4009e", "#61d6d6", "#f2f2f2"
			],
			isDark: true
		)
	]

	public static func allThemes() -> [String: EnhancedTheme] {
		var themes: [String: EnhancedTheme] = [:]

		// Add built-in AppTheme as EnhancedTheme
		for (name, appTheme) in AppTheme.predefined {
			themes[name] = EnhancedTheme(
				name: name,
				background: appTheme.background,
				text: appTheme.text,
				boldText: appTheme.boldText,
				cursor: appTheme.cursor,
				colorTable: appTheme.colorTable,
				isDark: appTheme.isDark
			)
		}

		// Add extended themes
		themes.merge(extendedThemes) { _, new in new }

		return themes
	}
}
