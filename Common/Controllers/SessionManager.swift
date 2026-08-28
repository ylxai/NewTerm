//
//  SessionManager.swift
//  NewTerm
//
//  Terminal session persistence - save and restore terminal state
//

import Foundation
import os.log

// MARK: - Session Data Model

public struct TerminalSession: Codable, Identifiable {
	public let id: UUID
	public var name: String
	public var workingDirectory: String?
	public var shell: String?
	public var environment: [String: String]
	public var scrollbackBuffer: [SessionLine]
	public var createdAt: Date
	public var lastActiveAt: Date
	public var screenSize: SessionScreenSize

	public struct SessionScreenSize: Codable {
		public var cols: UInt16
		public var rows: UInt16

		public init(cols: UInt16, rows: UInt16) {
			self.cols = cols
			self.rows = rows
		}
	}

	public init(name: String, workingDirectory: String? = nil) {
		self.id = UUID()
		self.name = name
		self.workingDirectory = workingDirectory
		self.shell = nil
		self.environment = [:]
		self.scrollbackBuffer = []
		self.createdAt = Date()
		self.lastActiveAt = Date()
		self.screenSize = SessionScreenSize(cols: 80, rows: 25)
	}
}

public struct SessionLine: Codable {
	public let content: String
	public let attributes: [SessionCharAttribute]

	public struct SessionCharAttribute: Codable {
		public var fgColor: String?
		public var bgColor: String?
		public var isBold: Bool
		public var isItalic: Bool
		public var isUnderline: Bool
		public var isStrikethrough: Bool

		public init() {
			self.fgColor = nil
			self.bgColor = nil
			self.isBold = false
			self.isItalic = false
			self.isUnderline = false
			self.isStrikethrough = false
		}
	}

	public init(content: String, attributes: [SessionCharAttribute] = []) {
		self.content = content
		self.attributes = attributes
	}
}

// MARK: - Session Manager

public class SessionManager {

	public static let shared = SessionManager()

	private static let sessionsDirectory: URL = {
		let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
		let dir = appSupport/NewTerm/Sessions
		try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
		return dir
	}()

	private static let logger = Logger(subsystem: "ws.hbang.Terminal", category: "SessionManager")

	private init() {}

	// MARK: - Save Session

	public func saveSession(_ session: TerminalSession) {
		let fileURL = Self.sessionsDirectory.appendingPathComponent("\(session.id.uuidString).json")
		do {
			let encoder = JSONEncoder()
			encoder.dateEncodingStrategy = .iso8601
			encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
			let data = try encoder.encode(session)
			try data.write(to: fileURL, options: .atomic)
			Self.logger.debug("Session saved: \(session.name)")
		} catch {
			Self.logger.error("Failed to save session: \(error)")
		}
	}

	// MARK: - Load Session

	public func loadSession(id: UUID) -> TerminalSession? {
		let fileURL = Self.sessionsDirectory.appendingPathComponent("\(id.uuidString).json")
		guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }

		do {
			let data = try Data(contentsOf: fileURL)
			let decoder = JSONDecoder()
			decoder.dateDecodingStrategy = .iso8601
			return try decoder.decode(TerminalSession.self, from: data)
		} catch {
			Self.logger.error("Failed to load session: \(error)")
			return nil
		}
	}

	// MARK: - List Sessions

	public func listSessions() -> [TerminalSession] {
		guard let files = try? FileManager.default.contentsOfDirectory(
			at: Self.sessionsDirectory,
			includingPropertiesForKeys: [.contentModificationDateKey]
		) else { return [] }

		var sessions: [TerminalSession] = []
		for file in files where file.pathExtension == "json" {
			if let session = loadSession(id: UUID(uuidString: file.deletingPathExtension().lastPathComponent) ?? UUID()) {
				sessions.append(session)
			}
		}

		return sessions.sorted { $0.lastActiveAt > $1.lastActiveAt }
	}

	// MARK: - Delete Session

	public func deleteSession(id: UUID) {
		let fileURL = Self.sessionsDirectory.appendingPathComponent("\(id.uuidString).json")
		try? FileManager.default.removeItem(at: fileURL)
		Self.logger.debug("Session deleted: \(id)")
	}

	public func deleteAllSessions() {
		guard let files = try? FileManager.default.contentsOfDirectory(
			at: Self.sessionsDirectory,
			includingPropertiesForKeys: nil
		) else { return }

		for file in files where file.pathExtension == "json" {
			try? FileManager.default.removeItem(at: file)
		}
		Self.logger.debug("All sessions deleted")
	}

	// MARK: - Auto-save

	public func createAutoSaveSession(terminalController: TerminalController, name: String? = nil) -> TerminalSession {
		var session = TerminalSession(
			name: name ?? "Session \(DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short))",
			workingDirectory: terminalController.getCurrentWorkingDirectory()
		)

		if let terminal = terminalController.terminal {
			session.scrollbackBuffer = captureTerminalBuffer(terminal: terminal)
			session.screenSize = TerminalSession.SessionScreenSize(
				cols: UInt16(terminal.cols),
				rows: UInt16(terminal.rows)
			)
		}

		session.shell = ProcessInfo.processInfo.environment["SHELL"]
		session.lastActiveAt = Date()
		return session
	}

	// MARK: - Capture Terminal Buffer

	private func captureTerminalBuffer(terminal: SwiftTerm.Terminal) -> [SessionLine] {
		var lines: [SessionLine] = []
		let scrollbackRows = terminal.getTopVisibleRow()
		let totalRows = scrollbackRows + terminal.rows

		for row in 0..<totalRows {
			if let line = terminal.getScrollInvariantLine(row: row) {
				var content = ""
				var attributes: [SessionLine.SessionCharAttribute] = []

				for col in 0..<terminal.cols {
					let cell = line[col]
					content += String(cell.getCharacter())

					var attr = SessionLine.SessionCharAttribute()
					let attribute = cell.attribute
					attr.isBold = attribute.style.contains(.bold)
					attr.isItalic = attribute.style.contains(.italic)
					attr.isUnderline = attribute.style.contains(.underline)
					attr.isStrikethrough = attribute.style.contains(.crossedOut)
					attributes.append(attr)
				}

				lines.append(SessionLine(content: content, attributes: attributes))
			}
		}

		return lines
	}

	// MARK: - Restore Session

	public func restoreSessionToTerminal(_ session: TerminalSession, terminalController: TerminalController) {
		// Feed scrollback buffer back to terminal
		for line in session.scrollbackBuffer {
			let data = (line.content + "\r\n").data(using: .utf8) ?? Data()
			terminalController.readInputStream(data)
		}
	}
}

// MARK: - Notification Extension

extension Notification.Name {
	public static let sessionDidSave = Notification.Name("NewTermSessionDidSave")
	public static let sessionDidRestore = Notification.Name("NewTermSessionDidRestore")
	public static let sessionListDidChange = Notification.Name("NewTermSessionListDidChange")
}
