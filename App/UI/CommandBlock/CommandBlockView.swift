//
//  CommandBlockView.swift
//  NewTerm
//
//  UI for viewing and managing command blocks
//

import SwiftUI
import NewTermCommon

struct CommandBlockView: View {

	@StateObject private var blockManager = CommandBlockManager.shared
	@State private var commandInput = ""
	@State private var showingDetail = false
	@State private var selectedBlock: CommandBlock?
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			VStack(spacing: 0) {
				// Command Input
				commandInputBar

				Divider()

				// Block List
				if blockManager.blocks.isEmpty {
					emptyState
				} else {
					blockList
				}
			}
			.navigationTitle("Command Blocks")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Close") {
						dismiss()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Menu {
						Button("Clear Completed") {
							blockManager.clearCompleted()
						}
						Button("Clear All", role: .destructive) {
							blockManager.clearAll()
						}
					} label: {
						Image(systemName: "ellipsis.circle")
					}
				}
			}
			.sheet(item: $selectedBlock) { block in
				CommandBlockDetailView(block: block)
			}
		}
	}

	// MARK: - Command Input Bar

	private var commandInputBar: some View {
		HStack(spacing: 12) {
			TextField("Enter command...", text: $commandInput)
				.font(.system(.body, design: .monospaced))
				.autocorrectionDisabled()
				.autocapitalization(.none)
				.onSubmit {
					executeCommand()
				}

			Button {
				executeCommand()
			} label: {
				Image(systemName: "play.circle.fill")
					.font(.title2)
					.foregroundColor(commandInput.isEmpty ? .gray : .green)
			}
			.disabled(commandInput.trimmingCharacters(in: .whitespaces).isEmpty)
		}
		.padding(.horizontal, 16)
		.padding(.vertical, 10)
	}

	// MARK: - Empty State

	private var emptyState: some View {
		VStack(spacing: 16) {
			Image(systemName: "terminal")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("No Command Blocks")
				.font(.headline)
				.foregroundColor(.secondary)

			Text("Execute commands to create isolated blocks with captured output.")
				.font(.subheadline)
				.foregroundColor(.secondary)
				.multilineTextAlignment(.center)
				.padding(.horizontal, 32)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}

	// MARK: - Block List

	private var blockList: some View {
		ScrollView {
			LazyVStack(spacing: 8) {
				ForEach(blockManager.blocks.reversed()) { block in
					CommandBlockRow(block: block)
						.onTapGesture {
							selectedBlock = block
						}
						.contextMenu {
							Button {
								copyOutput(block)
							} label: {
								Label("Copy Output", systemImage: "doc.on.doc")
							}

							if block.isRunning {
								Button(role: .destructive) {
									blockManager.cancelCommand(id: block.id)
								} label: {
									Label("Cancel", systemImage: "stop.circle")
								}
							}
						}
				}
			}
			.padding()
		}
	}

	// MARK: - Actions

	private func executeCommand() {
		let command = commandInput.trimmingCharacters(in: .whitespaces)
		guard !command.isEmpty else { return }

		blockManager.executeCommand(command)
		commandInput = ""
	}

	private func copyOutput(_ block: CommandBlock) {
		let fullOutput = "$ \(block.command)\n\(block.output)"
		UIPasteboard.general.string = fullOutput
	}
}

// MARK: - Command Block Row

struct CommandBlockRow: View {
	let block: CommandBlock

	var body: some View {
		HStack(spacing: 12) {
			// Status Icon
			Image(systemName: block.status.icon)
				.font(.title3)
				.foregroundColor(statusColor)
				.frame(width: 24)

			// Content
			VStack(alignment: .leading, spacing: 4) {
				Text(block.command)
					.font(.system(.subheadline, design: .monospaced))
					.lineLimit(1)
					.foregroundColor(.primary)

				if !block.output.isEmpty {
					Text(block.output.trimmingCharacters(in: .whitespacesAndNewlines))
						.font(.caption)
						.foregroundColor(.secondary)
						.lineLimit(2)
				}

				HStack(spacing: 8) {
					if let duration = block.duration {
						Text(duration, format: .timeInterval)
							.font(.caption2)
							.foregroundColor(.secondary)
					}

					if let exitCode = block.exitCode {
						Text("exit: \(exitCode)")
							.font(.caption2.monospaced())
							.foregroundColor(exitCode == 0 ? .green : .red)
					}
				}
			}

			Spacer()

			// Chevron
			Image(systemName: "chevron.right")
				.font(.caption)
				.foregroundColor(.secondary)
		}
		.padding(12)
		.background(Color(.systemGray6))
		.cornerRadius(10)
	}

	private var statusColor: Color {
		switch block.status {
		case .pending: return .gray
		case .running: return .blue
		case .completed: return .green
		case .failed: return .red
		case .cancelled: return .orange
		}
	}
}

// MARK: - Command Block Detail View

struct CommandBlockDetailView: View {
	let block: CommandBlock
	@State private var copiedOutput = false
	@State private var copiedError = false
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: 16) {
					// Command
					sectionHeader("Command")
					Text(block.command)
						.font(.system(.body, design: .monospaced))
						.padding(12)
						.background(Color(.systemGray6))
						.cornerRadius(8)

					// Status
					sectionHeader("Status")
					HStack {
						Label(block.status.rawValue.capitalized, systemImage: block.status.icon)
							.foregroundColor(statusColor)

						Spacer()

						if let exitCode = block.exitCode {
							Text("Exit Code: \(exitCode)")
								.font(.caption.monospaced())
								.foregroundColor(exitCode == 0 ? .green : .red)
						}
					}
					.padding(12)
					.background(Color(.systemGray6))
					.cornerRadius(8)

					// Timing
					sectionHeader("Timing")
					VStack(alignment: .leading, spacing: 4) {
						HStack {
							Text("Started:")
							Spacer()
							Text(block.startedAt, style: .time)
						}
						if let completedAt = block.completedAt {
							HStack {
								Text("Completed:")
								Spacer()
								Text(completedAt, style: .time)
							}
						}
						if let duration = block.duration {
							HStack {
								Text("Duration:")
								Spacer()
								Text(duration, format: .timeInterval)
							}
						}
					}
					.font(.subheadline)
					.padding(12)
					.background(Color(.systemGray6))
					.cornerRadius(8)

					// Output
					if !block.output.isEmpty {
						sectionHeaderWithCopy("Standard Output", copied: $copiedOutput) {
							copyToClipboard(block.output, flag: &$copiedOutput)
						}
						Text(block.output)
							.font(.system(.caption, design: .monospaced))
							.padding(12)
							.background(Color.black)
							.foregroundColor(.green)
							.cornerRadius(8)
					}

					// Error Output
					if !block.errorOutput.isEmpty {
						sectionHeaderWithCopy("Standard Error", copied: $copiedError) {
							copyToClipboard(block.errorOutput, flag: &$copiedError)
						}
						Text(block.errorOutput)
							.font(.system(.caption, design: .monospaced))
							.padding(12)
							.background(Color.red.opacity(0.1))
							.foregroundColor(.red)
							.cornerRadius(8)
					}
				}
				.padding()
			}
			.navigationTitle("Command Details")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarTrailing) {
					Button("Done") {
						dismiss()
					}
				}
			}
		}
	}

	private func sectionHeader(_ title: String) -> some View {
		Text(title)
			.font(.headline)
	}

	private func sectionHeaderWithCopy(_ title: String, copied: Binding<Bool>, action: @escaping () -> Void) -> some View {
		HStack {
			Text(title)
				.font(.headline)
			Spacer()
			Button {
				action()
			} label: {
				HStack(spacing: 4) {
					Image(systemName: copied.wrappedValue ? "checkmark" : "doc.on.doc")
					Text(copied.wrappedValue ? "Copied" : "Copy")
				}
				.font(.caption)
			}
		}
	}

	private func copyToClipboard(_ text: String, flag: Binding<Bool>) {
		UIPasteboard.general.string = text
		withAnimation { flag.wrappedValue = true }
		DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
			withAnimation { flag.wrappedValue = false }
		}
	}

	private var statusColor: Color {
		switch block.status {
		case .pending: return .gray
		case .running: return .blue
		case .completed: return .green
		case .failed: return .red
		case .cancelled: return .orange
		}
	}
}

// MARK: - Preview

struct CommandBlockView_Previews: PreviewProvider {
	static var previews: some View {
		CommandBlockView()
	}
}
