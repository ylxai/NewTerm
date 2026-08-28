//
//  SessionListView.swift
//  NewTerm
//
//  Browse and manage saved terminal sessions
//

import SwiftUI
import NewTermCommon

struct SessionListView: View {

	@State private var sessions: [TerminalSession] = []
	@State private var editingSession: TerminalSession?
	@State private var showingRenameAlert = false
	@State private var renameText = ""
	@Environment(\.dismiss) private var dismiss

	var onSelectSession: ((TerminalSession) -> Void)?

	var body: some View {
		NavigationStack {
			List {
				if sessions.isEmpty {
					emptyState
				} else {
					ForEach(sessions) { session in
						Button {
							onSelectSession?(session)
							dismiss()
						} label: {
							sessionRow(session)
						}
						.swipeActions(edge: .trailing) {
							Button(role: .destructive) {
								deleteSession(session)
							} label: {
								Label("Delete", systemImage: "trash")
							}

							Button {
								renameSession(session)
							} label: {
								Label("Rename", systemImage: "pencil")
							}
						}
					}
				}
			}
			.navigationTitle("Saved Sessions")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					if !sessions.isEmpty {
						Button("Clear All") {
							deleteAllSessions()
						}
						.foregroundColor(.red)
					}
				}
			}
			.alert("Rename Session", isPresented: $showingRenameAlert) {
				TextField("Session Name", text: $renameText)
				Button("Save") {
					if let session = editingSession {
						var updatedSession = session
						updatedSession.name = renameText
						SessionManager.shared.saveSession(updatedSession)
						loadSessions()
					}
				}
				Button("Cancel", role: .cancel) {}
			}
			.onAppear {
				loadSessions()
			}
		}
	}

	// MARK: - Empty State

	private var emptyState: some View {
		VStack(spacing: 16) {
			Image(systemName: "clock.arrow.circlepath")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("No Saved Sessions")
				.font(.headline)
				.foregroundColor(.secondary)

			Text("Terminal sessions will be saved automatically when you close a tab or background the app.")
				.font(.subheadline)
				.foregroundColor(.secondary)
				.multilineTextAlignment(.center)
				.padding(.horizontal, 32)
		}
		.frame(maxWidth: .infinity)
		.padding(.vertical, 40)
		.listRowSeparator(.hidden)
	}

	// MARK: - Session Row

	private func sessionRow(_ session: TerminalSession) -> some View {
		HStack(spacing: 12) {
			Image(systemName: "terminal")
				.font(.title3)
				.foregroundColor(.blue)
				.frame(width: 32)

			VStack(alignment: .leading, spacing: 4) {
				Text(session.name)
					.font(.body)
					.foregroundColor(.primary)

				HStack(spacing: 8) {
					if let dir = session.workingDirectory {
						Text(dir)
							.font(.caption)
							.foregroundColor(.secondary)
							.lineLimit(1)
					}
				}

				Text(session.lastActiveAt, style: .relative)
					.font(.caption2)
					.foregroundColor(.secondary)
			}

			Spacer()

			Image(systemName: "chevron.right")
				.font(.caption)
				.foregroundColor(.secondary)
		}
		.padding(.vertical, 4)
	}

	// MARK: - Actions

	private func loadSessions() {
		sessions = SessionManager.shared.listSessions()
	}

	private func deleteSession(_ session: TerminalSession) {
		SessionManager.shared.deleteSession(id: session.id)
		loadSessions()
	}

	private func deleteAllSessions() {
		SessionManager.shared.deleteAllSessions()
		loadSessions()
	}

	private func renameSession(_ session: TerminalSession) {
		editingSession = session
		renameText = session.name
		showingRenameAlert = true
	}
}

// MARK: - Preview

struct SessionListView_Previews: PreviewProvider {
	static var previews: some View {
		SessionListView()
	}
}
