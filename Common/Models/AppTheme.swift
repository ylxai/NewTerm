//
//  AppTheme.swift
//  NewTerm Common
//
//  Created by Adam Demasi on 5/4/21.
//

import Foundation

public struct AppTheme: Codable {

	public static let predefined: [String: AppTheme] = {
		let data = try! Data(contentsOf: Bundle.main.url(forResource: "Themes", withExtension: "plist")!)
		return try! PropertyListDecoder().decode([String: AppTheme].self, from: data)
	}()

	public let background: String
	public let text: String
	public let boldText: String
	public let cursor: String
	public let selection: String?

	public let colorTable: [String]?

	public let isDark: Bool

	public init() {
		// Fallback values
		background = "#000000"
		text = "#f2f2f2"
		boldText = "#ffffff"
		cursor = "#f2f2f2"
		selection = nil
		colorTable = nil
		isDark = true
	}

	public init(background: String, text: String, boldText: String, cursor: String, selection: String? = nil, colorTable: [String]? = nil, isDark: Bool) {
		self.background = background
		self.text = text
		self.boldText = boldText
		self.cursor = cursor
		self.selection = selection
		self.colorTable = colorTable
		self.isDark = isDark
	}

}
