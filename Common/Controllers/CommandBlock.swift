//
//  CommandBlock.swift
//  NewTerm
//
//  Command block system for isolating and monitoring individual commands
//

import Foundation
import os.log

// MARK: - Command Block Model

public struct CommandBlock: Identifiable, Codable {
	public let id: UUID
	public var command: String
	public var output: String
	public var errorOutput: String
	public var status: CommandStatus
	public var exitCode: Int32?
	public var startedAt: Date
	public var completedAt: Date?
	public var workingDirectory: String?

	public enum CommandStatus: String, Codable {
		case pending
		case running
		case completed
		case failed
		case cancelled

		public var icon: String {
			switch self {
			case .pending: return "clock"
			case .running: return "arrow.triangle.2.circlepath"
			case .completed: return "checkmark.circle.fill"
			case .failed: return "xmark.circle.fill"
			case .cancelled: return "stop.circle.fill"
			}
		}

		public var color: String {
			switch self {
			case .pending: return "gray"
			case .running: return "blue"
			case .completed: return "green"
			case .failed: return "red"
			case .cancelled: return "orange"
			}
		}
	}

	public init(command: String, workingDirectory: String? = nil) {
		self.id = UUID()
		self.command = command
		self.output = ""
		self.errorOutput = ""
		self.status = .pending
		self.exitCode = nil
		self.startedAt = Date()
		self.completedAt = nil
		self.workingDirectory = workingDirectory
	}

	public var duration: TimeInterval? {
		guard let completedAt = completedAt else { return nil }
		return completedAt.timeIntervalSince(startedAt)
	}

	public var isRunning: Bool {
		status == .running
	}

	public var isSuccess: Bool {
		status == .completed && (exitCode ?? 0) == 0
	}
}

// MARK: - Command Block Manager

public class CommandBlockManager: ObservableObject {

	public static let shared = CommandBlockManager()

	private static let logger = Logger(subsystem: "ws.hbang.Terminal", category: "CommandBlock")

	@Published public var blocks: [CommandBlock] = []
	@Published public var selectedBlockId: UUID?

	private var runningProcesses: [UUID: Process] = [:]

	private init() {}

	// MARK: - Execute Command

	@discardableResult
	public func executeCommand(_ command: String, workingDirectory: String? = nil) -> CommandBlock {
		var block = CommandBlock(command: command, workingDirectory: workingDirectory)
		block.status = .running

		DispatchQueue.main.async {
			self.blocks.append(block)
			self.selectedBlockId = block.id
		}

		let process = Process()
		let outputPipe = Pipe()
		let errorPipe = Pipe()

		process.executableURL = URL(fileURLWithPath: "/bin/bash")
		process.arguments = ["-c", command]
		process.standardOutput = outputPipe
		process.standardError = errorPipe

		if let dir = workingDirectory {
			process.currentDirectoryURL = URL(fileURLWithPath: dir)
		}

		// Capture output
		outputPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
			let data = handle.availableData
			if !data.isEmpty, let output = String(data: data, encoding: .utf8) {
				DispatchQueue.main.async {
					if let index = self?.blocks.firstIndex(where: { $0.id == block.id }) {
						self?.blocks[index].output += output
					}
				}
			}
		}

		errorPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
			let data = handle.availableData
			if !data.isEmpty, let error = String(data: data, encoding: .utf8) {
				DispatchQueue.main.async {
					if let index = self?.blocks.firstIndex(where: { $0.id == block.id }) {
						self?.blocks[index].errorOutput += error
					}
				}
			}
		}

		process.terminationHandler = { [weak self] process in
			DispatchQueue.main.async {
				if let index = self?.blocks.firstIndex(where: { $0.id == block.id }) {
					self?.blocks[index].exitCode = process.terminationStatus
					self?.blocks[index].status = process.terminationStatus == 0 ? .completed : .failed
					self?.blocks[index].completedAt = Date()
				}
				self?.runningProcesses.removeValue(forKey: block.id)
			}
			Self.logger.debug("Command completed: \(block.command) with status \(process.terminationStatus)")
		}

		runningProcesses[block.id] = process

		do {
			try process.run()
			DispatchQueue.main.async {
				if let index = self.blocks.firstIndex(where: { $0.id == block.id }) {
					self.blocks[index].status = .running
				}
			}
		} catch {
			DispatchQueue.main.async {
				if let index = self.blocks.firstIndex(where: { $0.id == block.id }) {
					self.blocks[index].status = .failed
					self.blocks[index].errorOutput = error.localizedDescription
					self.blocks[index].completedAt = Date()
				}
			}
			Self.logger.error("Failed to run command: \(error)")
		}

		return block
	}

	// MARK: - Cancel Command

	public func cancelCommand(id: UUID) {
		guard let process = runningProcesses[id] else { return }
		process.terminate()

		DispatchQueue.main.async {
			if let index = self.blocks.firstIndex(where: { $0.id == id }) {
				self.blocks[index].status = .cancelled
				self.blocks[index].completedAt = Date()
			}
		}
		runningProcesses.removeValue(forKey: id)
	}

	// MARK: - Clear Blocks

	public func clearCompleted() {
		DispatchQueue.main.async {
			self.blocks.removeAll { $0.status != .running }
		}
	}

	public func clearAll() {
		// Cancel all running commands
		for (id, process) in runningProcesses {
			process.terminate()
			if let index = blocks.firstIndex(where: { $0.id == id }) {
				blocks[index].status = .cancelled
				blocks[index].completedAt = Date()
			}
		}
		runningProcesses.removeAll()

		DispatchQueue.main.async {
			self.blocks.removeAll()
		}
	}

	// MARK: - Block Access

	public func getBlock(id: UUID) -> CommandBlock? {
		blocks.first { $0.id == id }
	}

	public func getRunningBlocks() -> [CommandBlock] {
		blocks.filter { $0.isRunning }
	}

	public func getCompletedBlocks() -> [CommandBlock] {
		blocks.filter { $0.status == .completed || $0.status == .failed }
	}
}

// MARK: - Notification

extension Notification.Name {
	public static let commandBlockDidStart = Notification.Name("NewTermCommandBlockDidStart")
	public static let commandBlockDidComplete = Notification.Name("NewTermCommandBlockDidComplete")
}
