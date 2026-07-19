//
//  TUILauncherView.swift
//  NewTerm
//
//  Built-in TUI tool launcher
//

import SwiftUI
import NewTermCommon

struct TUILauncherView: View {

	@State private var tools: [TUITool] = TUIToolRegistry.builtInTools
	@State private var selectedCategory: TUICategory? = nil
	@State private var searchText = ""
	@State private var showingInstallAlert = false
	@State private var selectedTool: TUITool?
	@Environment(\.dismiss) private var dismiss

	var filteredTools: [TUITool] {
		var result = tools

		if let category = selectedCategory {
			result = result.filter { $0.category == category }
		}

		if !searchText.isEmpty {
			result = result.filter {
				$0.name.localizedCaseInsensitiveContains(searchText) ||
				$0.displayName.localizedCaseInsensitiveContains(searchText) ||
				$0.description.localizedCaseInsensitiveContains(searchText)
			}
		}

		return result
	}

	var body: some View {
		NavigationStack {
			VStack(spacing: 0) {
				// Category Picker
				categoryPicker

				Divider()

				// Tool List
				if filteredTools.isEmpty {
					emptyState
				} else {
					toolList
				}
			}
			.navigationTitle("TUI Tools")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Button("Install All") {
						installAllMissing()
					}
					.font(.subheadline)
				}
			}
			.searchable(text: $searchText, prompt: "Search tools...")
			.alert("Install Tool", isPresented: $showingInstallAlert) {
				Button("Cancel", role: .cancel) {}
				Button("Install") {
					if let tool = selectedTool {
						installTool(tool)
					}
				}
			} message: {
				if let tool = selectedTool {
					Text("Install \(tool.displayName) using:\n\n\(tool.installCommand ?? "No install command available")")
				}
			}
		}
	}

	// MARK: - Category Picker

	private var categoryPicker: some View {
		ScrollView(.horizontal, showsIndicators: false) {
			HStack(spacing: 12) {
				// All
				categoryChip(title: "All", icon: "square.grid.2x2", isSelected: selectedCategory == nil) {
					selectedCategory = nil
				}

				ForEach(TUICategory.allCases, id: \.self) { category in
					categoryChip(
						title: category.rawValue,
						icon: category.icon,
						isSelected: selectedCategory == category
					) {
						selectedCategory = category
					}
				}
			}
			.padding(.horizontal)
			.padding(.vertical, 8)
		}
	}

	private func categoryChip(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
		Button(action: action) {
			HStack(spacing: 6) {
				Image(systemName: icon)
					.font(.caption)
				Text(title)
					.font(.subheadline)
			}
			.padding(.horizontal, 12)
			.padding(.vertical, 8)
			.background(isSelected ? Color.accentColor : Color(.systemGray6))
			.foregroundColor(isSelected ? .white : .primary)
			.cornerRadius(20)
		}
	}

	// MARK: - Empty State

	private var emptyState: some View {
		VStack(spacing: 16) {
			Image(systemName: "wrench.and.screwdriver")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("No Tools Found")
				.font(.headline)
				.foregroundColor(.secondary)

			Text("Try a different search or category.")
				.font(.subheadline)
				.foregroundColor(.secondary)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}

	// MARK: - Tool List

	private var toolList: some View {
		ScrollView {
			LazyVStack(spacing: 8) {
				ForEach(filteredTools) { tool in
					TUIToolRow(tool: tool) {
						launchTool(tool)
					} onInstall: {
						selectedTool = tool
						showingInstallAlert = true
					}
				}
			}
			.padding()
		}
	}

	// MARK: - Actions

	private func launchTool(_ tool: TUITool) {
		// This would launch the tool in a new terminal session
		NotificationCenter.default.post(
			name: .launchTUITool,
			object: nil,
			userInfo: ["tool": tool]
		)
		dismiss()
	}

	private func installTool(_ tool: TUITool) {
		guard let installCommand = tool.installCommand else { return }

		// This would trigger installation via terminal
		NotificationCenter.default.post(
			name: .installTUITool,
			object: nil,
			userInfo: ["tool": tool, "command": installCommand]
		)
	}

	private func installAllMissing() {
		let missingTools = tools.filter { !$0.isInstalled }
		for tool in missingTools {
			if let installCommand = tool.installCommand {
				NotificationCenter.default.post(
					name: .installTUITool,
					object: nil,
					userInfo: ["tool": tool, "command": installCommand]
				)
			}
		}
	}
}

// MARK: - Tool Row

struct TUIToolRow: View {
	let tool: TUITool
	let onLaunch: () -> Void
	let onInstall: () -> Void

	var body: some View {
		HStack(spacing: 12) {
			// Icon
			Image(systemName: tool.icon)
				.font(.title2)
				.foregroundColor(tool.isInstalled ? .green : .secondary)
				.frame(width: 40)

			// Info
			VStack(alignment: .leading, spacing: 4) {
				HStack {
					Text(tool.displayName)
						.font(.headline)

					if tool.isInstalled {
						Image(systemName: "checkmark.circle.fill")
							.foregroundColor(.green)
							.font(.caption)
					}
				}

				Text(tool.description)
					.font(.subheadline)
					.foregroundColor(.secondary)
					.lineLimit(2)

				Text(tool.category.rawValue)
					.font(.caption)
					.foregroundColor(.blue)
			}

			Spacer()

			// Actions
			if tool.isInstalled {
				Button(action: onLaunch) {
					Image(systemName: "play.circle.fill")
						.font(.title2)
						.foregroundColor(.blue)
				}
				.buttonStyle(.plain)
			} else {
				Button(action: onInstall) {
					Text("Install")
						.font(.subheadline)
						.padding(.horizontal, 12)
						.padding(.vertical, 6)
						.background(Color.blue)
						.foregroundColor(.white)
						.cornerRadius(8)
				}
				.buttonStyle(.plain)
			}
		}
		.padding(12)
		.background(Color(.systemGray6))
		.cornerRadius(12)
	}
}

// MARK: - Quick Launch Bar

struct TUIQuickLaunchBar: View {

	let onLaunch: (String) -> Void

	private let quickTools = [
		("terminal", "lazygit", "Git"),
		("folder", "yazi", "Files"),
		("doc.text", "bat", "View"),
		("doc.richtext", "glow", "Markdown"),
		("arrow.left.arrow.right", "delta", "Diff"),
		("magnifyingglass", "fzf", "Find")
	]

	var body: some View {
		ScrollView(.horizontal, showsIndicators: false) {
			HStack(spacing: 12) {
				ForEach(quickTools, id: \.1) { icon, command, label in
					Button {
						onLaunch(command)
					} label: {
						VStack(spacing: 4) {
							Image(systemName: icon)
								.font(.body)
							Text(label)
								.font(.caption2)
						}
						.frame(width: 50)
						.padding(.vertical, 8)
						.background(Color(.systemGray6))
						.cornerRadius(8)
					}
					.buttonStyle(.plain)
				}
			}
			.padding(.horizontal)
		}
	}
}

// MARK: - Notifications

extension Notification.Name {
	public static let launchTUITool = Notification.Name("NewTermLaunchTUITool")
	public static let installTUITool = Notification.Name("NewTermInstallTUITool")
}

// MARK: - Preview

struct TUILauncherView_Previews: PreviewProvider {
	static var previews: some View {
		TUILauncherView()
	}
}
