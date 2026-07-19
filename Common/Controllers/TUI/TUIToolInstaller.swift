//
//  TUIToolInstaller.swift
//  NewTerm
//
//  Auto-install TUI tools on jailbroken devices
//

import Foundation
import os.log

// MARK: - Installation Manager

public class TUIToolInstaller: ObservableObject {

	public static let shared = TUIToolInstaller()

	private static let logger = Logger(subsystem: "ws.hbang.Terminal", category: "TUIToolInstaller")

	@Published public var installedTools: Set<String> = []
	@Published public var isInstalling = false
	@Published public var installationProgress: [String: InstallationStatus] = [:]

	private init() {
		loadInstalledTools()
	}

	// MARK: - Installation Status

	public enum InstallationStatus {
		case pending
		case installing
		case completed
		case failed(String)

		public var progress: Double {
			switch self {
			case .pending: return 0
			case .installing: return 0.5
			case .completed: return 1.0
			case .failed: return 0
			}
		}
	}

	// MARK: - Install Tool

	public func installTool(_ tool: TUITool, completion: ((Bool) -> Void)? = nil) {
		guard let installCommand = tool.installCommand else {
			Self.logger.warning("No install command for \(tool.name)")
			completion?(false)
			return
		}

		guard !installedTools.contains(tool.name) else {
			Self.logger.info("\(tool.name) is already installed")
			completion?(true)
			return
		}

		DispatchQueue.main.async {
			self.isInstalling = true
			self.installationProgress[tool.name] = .installing
		}

		// Detect package manager and run install
		let fullCommand = detectPackageManager() + " " + installCommand

		executeCommand(fullCommand) { [weak self] success, output in
			DispatchQueue.main.async {
				self?.isInstalling = false

				if success {
					self?.installedTools.insert(tool.name)
					self?.installationProgress[tool.name] = .completed
					self?.saveInstalledTools()
					Self.logger.info("Successfully installed \(tool.name)")
				} else {
					self?.installationProgress[tool.name] = .failed(output)
					Self.logger.error("Failed to install \(tool.name): \(output)")
				}

				completion?(success)
			}
		}
	}

	// MARK: - Uninstall Tool

	public func uninstallTool(_ tool: TUITool, completion: ((Bool) -> Void)? = nil) {
		let command = "brew uninstall \(tool.name) || npm uninstall -g \(tool.name)"

		executeCommand(command) { [weak self] success, _ in
			DispatchQueue.main.async {
				if success {
					self?.installedTools.remove(tool.name)
					self?.saveInstalledTools()
				}
				completion?(success)
			}
		}
	}

	// MARK: - Check Installation

	public func checkInstallation(_ tool: TUITool) -> Bool {
		return installedTools.contains(tool.name)
	}

	public func checkAllInstallations() {
		for tool in TUIToolRegistry.builtInTools {
			let command = "which \(tool.command) >/dev/null 2>&1"
			executeCommand(command) { [weak self] installed, _ in
				DispatchQueue.main.async {
					if installed {
						self?.installedTools.insert(tool.name)
					}
				}
			}
		}
	}

	// MARK: - Package Manager Detection

	private func detectPackageManager() -> String {
		// Check for different package managers
		let checks = [
			("which brew", "brew install"),
			("which apt", "sudo apt install -y"),
			("which yum", "sudo yum install -y"),
			("which dnf", "sudo dnf install -y"),
			("which pacman", "sudo pacman -S --noconfirm"),
			("which apk", "sudo apk add"),
			("which pkg", "sudo pkg install -y"),
			("which nix-env", "nix-env -i"),
			("which guix", "guix package -i"),
			("which snap", "sudo snap install"),
			("which xbps-install", "sudo xbps-install -Sy"),
		]

		for (check, installer) in checks {
			let result = executeCommandSync(check)
			if !result.isEmpty {
				return installer
			}
		}

		// Fallback: try curl-based installation
		return "curl -sSL"
	}

	// MARK: - Command Execution

	private func executeCommand(_ command: String, completion: @escaping (Bool, String) -> Void) {
		DispatchQueue.global(qos: .userInitiated).async {
			let process = Process()
			let pipe = Pipe()

			process.executableURL = URL(fileURLWithPath: "/bin/bash")
			process.arguments = ["-c", command]
			process.standardOutput = pipe
			process.standardError = pipe

			process.terminationHandler = { process in
				let data = pipe.fileHandleForReading.readDataToEndOfFile()
				let output = String(data: data, encoding: .utf8) ?? ""
				completion(process.terminationStatus == 0, output)
			}

			do {
				try process.run()
			} catch {
				completion(false, error.localizedDescription)
			}
		}
	}

	private func executeCommandSync(_ command: String) -> String {
		let process = Process()
		let pipe = Pipe()

		process.executableURL = URL(fileURLWithPath: "/bin/bash")
		process.arguments = ["-c", command]
		process.standardOutput = pipe
		process.standardError = pipe

		do {
			try process.run()
			process.waitUntilExit()
			let data = pipe.fileHandleForReading.readDataToEndOfFile()
			return String(data: data, encoding: .utf8) ?? ""
		} catch {
			return ""
		}
	}

	// MARK: - Persistence

	private func saveInstalledTools() {
		UserDefaults.standard.set(Array(installedTools), forKey: "installedTUITools")
	}

	private func loadInstalledTools() {
		if let tools = UserDefaults.standard.stringArray(forKey: "installedTUITools") {
			installedTools = Set(tools)
		}
	}
}
