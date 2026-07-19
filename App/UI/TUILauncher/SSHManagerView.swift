//
//  SSHManagerView.swift
//  NewTerm
//
//  SSH profile manager UI
//

import SwiftUI
import NewTermCommon

struct SSHManagerView: View {

	@StateObject private var sshManager = SSHManager.shared
	@State private var showingAddProfile = false
	@State private var editingProfile: SSHProfile?
	@State private var searchText = ""
	@State private var selectedTab: SSHTab = .profiles
	@Environment(\.dismiss) private var dismiss

	enum SSHTab: String, CaseIterable {
		case profiles = "Profiles"
		case recent = "Recent"
	}

	var filteredProfiles: [SSHProfile] {
		if searchText.isEmpty {
			return sshManager.profiles
		}
		return sshManager.searchProfiles(query: searchText)
	}

	var body: some View {
		NavigationStack {
			VStack(spacing: 0) {
				// Tab Picker
				Picker("Tab", selection: $selectedTab) {
					ForEach(SSHTab.allCases, id: \.self) { tab in
						Text(tab.rawValue).tag(tab)
					}
				}
				.pickerStyle(.segmented)
				.padding()

				// Content
				if selectedTab == .profiles {
					profileList
				} else {
					recentList
				}
			}
			.navigationTitle("SSH Manager")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Button {
						showingAddProfile = true
					} label: {
						Image(systemName: "plus")
					}
				}
			}
			.searchable(text: $searchText, prompt: "Search profiles...")
			.sheet(isPresented: $showingAddProfile) {
				SSHProfileEditorView()
			}
			.sheet(item: $editingProfile) { profile in
				SSHProfileEditorView(profile: profile)
			}
		}
	}

	// MARK: - Profile List

	private var profileList: some View {
		Group {
			if filteredProfiles.isEmpty {
				emptyState
			} else {
				List {
					ForEach(filteredProfiles) { profile in
						SSHProfileRow(profile: profile) {
							sshManager.connect(to: profile)
							dismiss()
						} onEdit: {
							editingProfile = profile
						} onDelete: {
							sshManager.deleteProfile(id: profile.id)
						}
					}
				}
				.listStyle(.plain)
			}
		}
	}

	// MARK: - Recent List

	private var recentList: some View {
		Group {
			if sshManager.recentConnections.isEmpty {
				VStack(spacing: 16) {
					Image(systemName: "clock")
						.font(.system(size: 48))
						.foregroundColor(.secondary)

					Text("No Recent Connections")
						.font(.headline)
						.foregroundColor(.secondary)

					Text("Connect to a server to see it here.")
						.font(.subheadline)
						.foregroundColor(.secondary)
				}
				.frame(maxWidth: .infinity, maxHeight: .infinity)
			} else {
				List {
					ForEach(sshManager.recentConnections) { profile in
						SSHProfileRow(profile: profile) {
							sshManager.connect(to: profile)
							dismiss()
						} onEdit: {
							editingProfile = profile
						} onDelete: {
							sshManager.deleteProfile(id: profile.id)
						}
					}
				}
				.listStyle(.plain)
			}
		}
	}

	// MARK: - Empty State

	private var emptyState: some View {
		VStack(spacing: 16) {
			Image(systemName: "network")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("No SSH Profiles")
				.font(.headline)
				.foregroundColor(.secondary)

			Text("Add a profile to quickly connect to your servers.")
				.font(.subheadline)
				.foregroundColor(.secondary)
				.multilineTextAlignment(.center)

			Button("Add Profile") {
				showingAddProfile = true
			}
			.buttonStyle(.borderedProminent)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}
}

// MARK: - SSH Profile Row

struct SSHProfileRow: View {
	let profile: SSHProfile
	let onConnect: () -> Void
	let onEdit: () -> Void
	let onDelete: () -> Void

	var body: some View {
		HStack(spacing: 12) {
			// Server Icon
			Image(systemName: "server.rack")
				.font(.title2)
				.foregroundColor(.blue)
				.frame(width: 40)

			// Info
			VStack(alignment: .leading, spacing: 4) {
				Text(profile.name)
					.font(.headline)

				Text("\(profile.username)@\(profile.host)")
					.font(.subheadline)
					.foregroundColor(.secondary)

				HStack(spacing: 8) {
					if profile.port != 22 {
						Text("Port: \(profile.port)")
							.font(.caption)
							.foregroundColor(.secondary)
					}

					if let lastConnected = profile.lastConnected {
						Text("Last: \(lastConnected, style: .relative) ago")
							.font(.caption)
							.foregroundColor(.secondary)
					}
				}

				if !profile.tags.isEmpty {
					HStack(spacing: 4) {
						ForEach(profile.tags.prefix(3), id: \.self) { tag in
							Text(tag)
								.font(.caption2)
								.padding(.horizontal, 6)
								.padding(.vertical, 2)
								.background(Color.blue.opacity(0.2))
								.foregroundColor(.blue)
								.cornerRadius(4)
						}
					}
				}
			}

			Spacer()

			// Actions
			HStack(spacing: 8) {
				Button(action: onConnect) {
					Image(systemName: "play.circle.fill")
						.font(.title2)
						.foregroundColor(.green)
				}
				.buttonStyle(.plain)

				Menu {
					Button("Edit", action: onEdit)
					Button("Delete", role: .destructive, action: onDelete)
				} label: {
					Image(systemName: "ellipsis.circle")
						.foregroundColor(.secondary)
				}
			}
		}
		.padding(.vertical, 4)
	}
}

// MARK: - Profile Editor

struct SSHProfileEditorView: View {

	let profile: SSHProfile?
	@StateObject private var sshManager = SSHManager.shared
	@Environment(\.dismiss) private var dismiss

	@State private var name = ""
	@State private var host = ""
	@State private var port = "22"
	@State private var username = ""
	@State private var keyPath = ""
	@State private var proxyJump = ""
	@State private var tags = ""

	var isEditing: Bool { profile != nil }

	var body: some View {
		NavigationStack {
			Form {
				Section("Connection") {
					TextField("Profile Name", text: $name)
					TextField("Host", text: $host)
						.autocapitalization(.none)
						.autocorrectionDisabled()
					TextField("Port", text: $port)
						.keyboardType(.numberPad)
					TextField("Username", text: $username)
						.autocapitalization(.none)
						.autocorrectionDisabled()
				}

				Section("Authentication") {
					TextField("Key Path (optional)", text: $keyPath)
						.autocapitalization(.none)
						.autocorrectionDisabled()
					TextField("Proxy Jump (optional)", text: $proxyJump)
						.autocapitalization(.none)
						.autocorrectionDisabled()
				}

				Section("Organization") {
					TextField("Tags (comma separated)", text: $tags)
						.autocapitalization(.none)
						.autocorrectionDisabled()
				}

				Section {
					Button {
						let profile = buildProfile()
						if let existing = self.profile {
							var updated = profile
							updated.id = existing.id
							sshManager.updateProfile(updated)
						} else {
							sshManager.addProfile(profile)
						}
						dismiss()
					} label: {
						Text(isEditing ? "Save Changes" : "Add Profile")
							.frame(maxWidth: .infinity)
					}
					.disabled(name.isEmpty || host.isEmpty || username.isEmpty)
				}
			}
			.navigationTitle(isEditing ? "Edit Profile" : "New Profile")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Cancel") {
						dismiss()
					}
				}
			}
			.onAppear {
				if let profile = profile {
					name = profile.name
					host = profile.host
					port = String(profile.port)
					username = profile.username
					keyPath = profile.keyPath ?? ""
					proxyJump = profile.proxyJump ?? ""
					tags = profile.tags.joined(separator: ", ")
				} else {
					username = NSUserName()
				}
			}
		}
	}

	private func buildProfile() -> SSHProfile {
		let parsedTags = tags
			.split(separator: ",")
			.map { $0.trimmingCharacters(in: .whitespaces) }
			.filter { !$0.isEmpty }

		return SSHProfile(
			name: name,
			host: host,
			port: UInt16(port) ?? 22,
			username: username,
			keyPath: keyPath.isEmpty ? nil : keyPath,
			proxyJump: proxyJump.isEmpty ? nil : proxyJump,
			tags: parsedTags
		)
	}
}

// MARK: - Quick Connect Button

struct QuickSSHConnectButton: View {

	@State private var showingConnect = false
	@State private var hostInput = ""
	@State private var usernameInput = ""

	let onConnect: (String, String) -> Void

	var body: some View {
		Button {
			showingConnect = true
		} label: {
			Image(systemName: "network")
		}
		.alert("Quick SSH Connect", isPresented: $showingConnect) {
			TextField("Host", text: $hostInput)
				.autocapitalization(.none)
				.autocorrectionDisabled()
			TextField("Username", text: $usernameInput)
				.autocapitalization(.none)
				.autocorrectionDisabled()
			Button("Connect") {
				onConnect(hostInput, usernameInput)
			}
			Button("Cancel", role: .cancel) {}
		} message: {
			Text("Enter SSH server details")
		}
	}
}

// MARK: - Preview

struct SSHManagerView_Previews: PreviewProvider {
	static var previews: some View {
		SSHManagerView()
	}
}
