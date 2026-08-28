//
//  ClipboardHistoryView.swift
//  NewTerm
//
//  Clipboard history and management UI
//

import SwiftUI
import NewTermCommon

struct ClipboardHistoryView: View {

	@StateObject private var clipboardManager = ClipboardManager.shared
	@State private var searchText = ""
	@State private var selectedItems: Set<UUID> = []
	@State private var isEditing = false
	@Environment(\.dismiss) private var dismiss

	var onSelectItem: ((String) -> Void)?

	var filteredItems: [ClipboardItem] {
		if searchText.isEmpty {
			return clipboardManager.clipboardHistory.reversed()
		}
		return clipboardManager.clipboardHistory.filter {
			$0.content.localizedCaseInsensitiveContains(searchText)
		}.reversed()
	}

	var body: some View {
		NavigationStack {
			Group {
				if clipboardManager.clipboardHistory.isEmpty {
					emptyState
				} else {
					itemList
				}
			}
			.navigationTitle("Clipboard History")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Menu {
						Button("Clear All", role: .destructive) {
							clipboardManager.clearHistory()
						}
					} label: {
						Image(systemName: "ellipsis.circle")
					}
				}
			}
			.searchable(text: $searchText, prompt: "Search clipboard...")
		}
	}

	// MARK: - Empty State

	private var emptyState: some View {
		VStack(spacing: 16) {
			Image(systemName: "clipboard")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("No Clipboard History")
				.font(.headline)
				.foregroundColor(.secondary)

			Text("Copied text will appear here for quick access.")
				.font(.subheadline)
				.foregroundColor(.secondary)
				.multilineTextAlignment(.center)
				.padding(.horizontal, 32)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}

	// MARK: - Item List

	private var itemList: some View {
		List {
			ForEach(filteredItems) { item in
				clipboardItemRow(item)
					.onTapGesture {
						if isEditing {
							toggleSelection(item.id)
						} else {
							onSelectItem?(item.content)
							clipboardManager.copyText(item.content)
							dismiss()
						}
					}
			}
			 onDelete { indexSet in
				let items = Array(filteredItems)
				for index in indexSet {
					clipboardManager.deleteHistoryItem(id: items[index].id)
				}
			}
		}
		.listStyle(.plain)
	}

	// MARK: - Item Row

	private func clipboardItemRow(_ item: ClipboardItem) -> some View {
		HStack(spacing: 12) {
			// Source icon
			Image(systemName: sourceIcon(item.source))
				.font(.caption)
				.foregroundColor(.secondary)
				.frame(width: 20)

			// Content
			VStack(alignment: .leading, spacing: 4) {
				Text(item.preview)
					.font(.subheadline)
					.lineLimit(2)
					.foregroundColor(.primary)

				HStack(spacing: 8) {
					Text(item.timestamp, style: .relative)
						.font(.caption2)
						.foregroundColor(.secondary)

					Text("\(item.content.count) chars")
						.font(.caption2)
						.foregroundColor(.secondary)
				}
			}

			Spacer()

			// Actions
			if !isEditing {
				Button {
					clipboardManager.copyText(item.content)
				} label: {
					Image(systemName: "doc.on.doc")
						.foregroundColor(.blue)
				}
				.buttonStyle(.plain)
			}
		}
		.padding(.vertical, 4)
	}

	// MARK: - Helpers

	private func sourceIcon(_ source: ClipboardSource) -> String {
		switch source {
		case .terminal: return "terminal"
		case .selection: return "text.select"
		case .command: return "chevron.left.forwardslash.chevron.right"
		case .paste: return "doc.on.clipboard"
		case .external: return "arrow.down.doc"
		}
	}

	private func toggleSelection(_ id: UUID) {
		if selectedItems.contains(id) {
			selectedItems.remove(id)
		} else {
			selectedItems.insert(id)
		}
	}
}

// MARK: - Quick Paste Button

struct QuickPasteButton: View {
	@StateObject private var clipboardManager = ClipboardManager.shared
	@State private var showingHistory = false
	@State private var lastPastedText: String?

	let terminalController: TerminalController

	var body: some View {
		Button {
			showingHistory = true
		} label: {
			Image(systemName: "clipboard")
		}
		.sheet(isPresented: $showingHistory) {
			ClipboardHistoryView { text in
				// Paste selected text
				let data = text.data(using: .utf8) ?? Data()
				terminalController.write(data)
				lastPastedText = text
			}
		}
	}
}

// MARK: - Preview

struct ClipboardHistoryView_Previews: PreviewProvider {
	static var previews: some View {
		ClipboardHistoryView()
	}
}
