//
//  ClipboardManager.swift
//  NewTerm
//
//  Enhanced clipboard support for terminal text operations
//

import Foundation
import UIKit
import os.log

// MARK: - Clipboard Manager

public class ClipboardManager: ObservableObject {

	public static let shared = ClipboardManager()

	private static let logger = Logger(subsystem: "ws.hbang.Terminal", category: "ClipboardManager")

	// Clipboard history
	@Published public var clipboardHistory: [ClipboardItem] = []
	@Published public var lastCopiedText: String?

	private let maxHistoryItems = 50

	private init() {
		loadHistory()
	}

	// MARK: - Copy Operations

	public func copyText(_ text: String, source: ClipboardSource = .terminal) {
		guard !text.isEmpty else { return }

		UIPasteboard.general.string = text

		let item = ClipboardItem(
			content: text,
			source: source,
			timestamp: Date()
		)

		DispatchQueue.main.async {
			self.lastCopiedText = text
			self.addToHistory(item)
		}

		Self.logger.debug("Copied \(text.count) characters from \(source.rawValue)")
	}

	public func copyTerminalSelection(_ text: String, workingDirectory: String? = nil) {
		var enrichedText = text

		// Add context metadata as comment
		if let dir = workingDirectory {
			enrichedText = "# From: \(dir)\n\(text)"
		}

		copyText(enrichedText, source: .selection)
	}

	public func copyCommand(_ command: String, output: String? = nil) {
		var text = command
		if let output = output, !output.isEmpty {
			text += "\n\n# Output:\n\(output)"
		}
		copyText(text, source: .command)
	}

	// MARK: - Paste Operations

	public func pasteFromClipboard() -> String? {
		return UIPasteboard.general.string
	}

	public func pasteAndExecute(terminalController: TerminalController) {
		guard let text = pasteFromClipboard(), !text.isEmpty else { return }

		// Clean the text - remove trailing newlines, handle line endings
		let cleaned = text
			.trimmingCharacters(in: .whitespacesAndNewlines)
			.replacingOccurrences(of: "\r\n", with: "\n")
			.replacingOccurrences(of: "\r", with: "\n")

		// Send to terminal
		let data = cleaned.data(using: .utf8) ?? Data()
		terminalController.write(data)

		// Add to history
		let item = ClipboardItem(
			content: cleaned,
			source: .paste,
			timestamp: Date()
		)
		addToHistory(item)

		Self.logger.debug("Pasted \(cleaned.count) characters")
	}

	public func pasteFromHistory(index: Int, terminalController: TerminalController) {
		guard index < clipboardHistory.count else { return }
		let item = clipboardHistory[index]
		pasteText(item.content, terminalController: terminalController)
	}

	private func pasteText(_ text: String, terminalController: TerminalController) {
		let data = text.data(using: .utf8) ?? Data()
		terminalController.write(data)
	}

	// MARK: - Selection Operations

	public func selectAll(terminalController: TerminalController) -> String? {
		return terminalController.getTerminalContext(maxLines: 1000)
	}

	public func selectLine(terminalController: TerminalController, at row: Int) -> String? {
		guard let terminal = terminalController.terminal else { return nil }

		let scrollbackRows = terminal.getTopVisibleRow()
		let targetRow = scrollbackRows + row

		guard let line = terminal.getScrollInvariantLine(row: targetRow) else { return nil }

		var lineText = ""
		for col in 0..<terminal.cols {
			lineText += String(line[col].getCharacter())
		}
		return lineText.trimmingCharacters(in: .whitespaces)
	}

	public func selectWord(terminalController: TerminalController, at row: Int, col: Int) -> String? {
		guard let terminal = terminalController.terminal else { return nil }

		let scrollbackRows = terminal.getTopVisibleRow()
		let targetRow = scrollbackRows + row

		guard let line = terminal.getScrollInvariantLine(row: targetRow) else { return nil }

		// Find word boundaries
		var startCol = col
		var endCol = col

		// Move start to beginning of word
		while startCol > 0 {
			let char = line[startCol - 1].getCharacter()
			if char.isWhitespace || char == "\0" {
				break
			}
			startCol -= 1
		}

		// Move end to end of word
		while endCol < terminal.cols - 1 {
			let char = line[endCol + 1].getCharacter()
			if char.isWhitespace || char == "\0" {
				break
			}
			endCol += 1
		}

		// Extract word
		var word = ""
		for col in startCol...endCol {
			word += String(line[col].getCharacter())
		}
		return word.trimmingCharacters(in: .whitespacesAndNewlines)
	}

	// MARK: - History Management

	private func addToHistory(_ item: ClipboardItem) {
		// Don't add duplicates
		if let last = clipboardHistory.last, last.content == item.content {
			return
		}

		clipboardHistory.append(item)

		// Trim history
		if clipboardHistory.count > maxHistoryItems {
			clipboardHistory.removeFirst(clipboardHistory.count - maxHistoryItems)
		}

		saveHistory()
	}

	public func clearHistory() {
		DispatchQueue.main.async {
			self.clipboardHistory.removeAll()
		}
		saveHistory()
	}

	public func deleteHistoryItem(id: UUID) {
		DispatchQueue.main.async {
			self.clipboardHistory.removeAll { $0.id == id }
		}
		saveHistory()
	}

	// MARK: - Persistence

	private func saveHistory() {
		if let data = try? JSONEncoder().encode(clipboardHistory) {
			UserDefaults.standard.set(data, forKey: "clipboardHistory")
		}
	}

	private func loadHistory() {
		if let data = UserDefaults.standard.data(forKey: "clipboardHistory"),
			 let history = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
			clipboardHistory = history
		}
	}
}

// MARK: - Clipboard Item

public struct ClipboardItem: Identifiable, Codable {
	public let id: UUID
	public let content: String
	public let source: ClipboardSource
	public let timestamp: Date

	public init(content: String, source: ClipboardSource, timestamp: Date) {
		self.id = UUID()
		self.content = content
		self.source = source
		self.timestamp = timestamp
	}

	public var preview: String {
		let lines = content.components(separatedBy: .newlines)
		if lines.count > 1 {
			return lines[0] + "..."
		}
		return String(content.prefix(100))
	}
}

public enum ClipboardSource: String, Codable {
	case terminal
	case selection
	case command
	case paste
	case external

	public var icon: String {
		switch self {
		case .terminal: return "terminal"
		case .selection: return "text.select"
		case .command: return "command"
		case .paste: return "doc.on.clipboard"
		case .external: return "arrow.down.doc"
		}
	}
}
