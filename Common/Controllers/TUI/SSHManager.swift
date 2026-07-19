//
//  SSHManager.swift
//  NewTerm
//
//  Built-in SSH session manager
//

import Foundation
import os.log

// MARK: - SSH Profile

public struct SSHProfile: Identifiable, Codable {
	public let id: UUID
	public var name: String
	public var host: String
	public var port: UInt16
	public var username: String
	public var keyPath: String?
	public var identityFile: String?
	public var proxyJump: String?
	public var lastConnected: Date?
	public var connectionCount: Int
	public var tags: [String]

	public init(
		name: String,
		host: String,
		port: UInt16 = 22,
		username: String,
		keyPath: String? = nil,
		identityFile: String? = nil,
		proxyJump: String? = nil,
		tags: [String] = []
	) {
		self.id = UUID()
		self.name = name
		self.host = host
		self.port = port
		self.username = username
		self.keyPath = keyPath
		self.identityFile = identityFile
		self.proxyJump = proxyJump
		self.lastConnected = nil
		self.connectionCount = 0
		self.tags = tags
	}

	public var sshCommand: String {
		var cmd = "ssh"

		if port != 22 {
			cmd += " -p \(port)"
		}

		if let keyPath = keyPath {
			cmd += " -i \(keyPath)"
		}

		if let proxyJump = proxyJump {
			cmd += " -J \(proxyJump)"
		}

		cmd += " \(username)@\(host)"
		return cmd
	}
}

// MARK: - SSH Manager

public class SSHManager: ObservableObject {

	public static let shared = SSHManager()

	private static let logger = Logger(subsystem: "ws.hbang.Terminal", category: "SSHManager")

	@Published public var profiles: [SSHProfile] = []
	@Published public var recentConnections: [SSHProfile] = []

	private let maxRecent = 20

	private init() {
		loadProfiles()
	}

	// MARK: - Profile Management

	public func addProfile(_ profile: SSHProfile) {
		DispatchQueue.main.async {
			self.profiles.append(profile)
		}
		saveProfiles()
	}

	public func updateProfile(_ profile: SSHProfile) {
		DispatchQueue.main.async {
			if let index = self.profiles.firstIndex(where: { $0.id == profile.id }) {
				self.profiles[index] = profile
			}
		}
		saveProfiles()
	}

	public func deleteProfile(id: UUID) {
		DispatchQueue.main.async {
			self.profiles.removeAll { $0.id == id }
		}
		saveProfiles()
	}

	// MARK: - Connection

	public func connect(to profile: SSHProfile) {
		// Update stats
		var updatedProfile = profile
		updatedProfile.lastConnected = Date()
		updatedProfile.connectionCount += 1
		updateProfile(updatedProfile)

		// Add to recent
		DispatchQueue.main.async {
			self.recentConnections.removeAll { $0.id == profile.id }
			self.recentConnections.insert(updatedProfile, at: 0)
			if self.recentConnections.count > self.maxRecent {
				self.recentConnections.removeLast()
			}
		}

		// Launch SSH session
		NotificationCenter.default.post(
			name: .launchSSHSession,
			object: nil,
			userInfo: ["profile": updatedProfile]
		)

		Self.logger.debug("Connecting to \(profile.name) at \(profile.host)")
	}

	public func quickConnect(host: String, username: String = NSUserName(), port: UInt16 = 22) {
		let profile = SSHProfile(
			name: host,
			host: host,
			port: port,
			username: username
		)
		connect(to: profile)
	}

	// MARK: - Search

	public func searchProfiles(query: String) -> [SSHProfile] {
		guard !query.isEmpty else { return profiles }

		return profiles.filter {
			$0.name.localizedCaseInsensitiveContains(query) ||
			$0.host.localizedCaseInsensitiveContains(query) ||
			$0.username.localizedCaseInsensitiveContains(query) ||
			$0.tags.contains(where: { $0.localizedCaseInsensitiveContains(query) })
		}
	}

	public func profiles(withTag tag: String) -> [SSHProfile] {
		profiles.filter { $0.tags.contains(tag) }
	}

	public var allTags: [String] {
		let allTags = profiles.flatMap { $0.tags }
		return Array(Set(allTags)).sorted()
	}

	// MARK: - Import/Export

	public func exportProfiles() -> Data? {
		try? JSONEncoder().encode(profiles)
	}

	public func importProfiles(from data: Data) {
		guard let imported = try? JSONDecoder().decode([SSHProfile].self, from: data) else { return }
		DispatchQueue.main.async {
			self.profiles.append(contentsOf: imported)
		}
		saveProfiles()
	}

	// MARK: - Persistence

	private func saveProfiles() {
		if let data = try? JSONEncoder().encode(profiles) {
			UserDefaults.standard.set(data, forKey: "sshProfiles")
		}
	}

	private func loadProfiles() {
		if let data = UserDefaults.standard.data(forKey: "sshProfiles"),
			 let loaded = try? JSONDecoder().decode([SSHProfile].self, from: data) {
			profiles = loaded
		}
	}
}

// MARK: - Notification

extension Notification.Name {
	public static let launchSSHSession = Notification.Name("NewTermLaunchSSHSession")
}
