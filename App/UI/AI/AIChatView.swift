//
//  AIChatView.swift
//  NewTerm
//
//  AI Chat interface for terminal assistant
//

import SwiftUI
import NewTermCommon

struct AIChatView: View {

	@StateObject private var aiController = AIController.shared
	@State private var inputText = ""
	@State private var showingSettings = false
	@State private var terminalContext: String?

	var body: some View {
		NavigationStack {
			VStack(spacing: 0) {
				// Messages
				ScrollViewReader { proxy in
					ScrollView {
						LazyVStack(spacing: 12) {
							if aiController.messages.isEmpty {
								emptyStateView
							} else {
								ForEach(aiController.messages) { message in
									AIChatMessageView(message: message)
										.id(message.id)
								}
							}

							if aiController.isLoading {
								loadingIndicator
							}
						}
						.padding()
					}
					.onChange(of: aiController.messages.count) { _ in
						if let lastMessage = aiController.messages.last {
							withAnimation {
								proxy.scrollTo(lastMessage.id, anchor: .bottom)
							}
						}
					}
				}

				// Error banner
				if let error = aiController.lastError {
					HStack {
						Image(systemName: "exclamationmark.triangle.fill")
							.foregroundColor(.yellow)
						Text(error)
							.font(.caption)
							.foregroundColor(.secondary)
						Spacer()
						Button {
							aiController.lastError = nil
						} label: {
							Image(systemName: "xmark.circle.fill")
								.foregroundColor(.secondary)
						}
					}
					.padding(8)
					.background(Color(.systemGray6))
				}

				// Input
				aiInputBar
			}
			.navigationTitle("AI Assistant")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarLeading) {
					Button("Clear") {
						aiController.clearHistory()
					}
				}
				ToolbarItem(placement: .navigationBarTrailing) {
					Button {
						showingSettings = true
					} label: {
						Image(systemName: "gearshape")
					}
				}
			}
			.sheet(isPresented: $showingSettings) {
				AISettingsView()
			}
		}
	}

	// MARK: - Empty State

	private var emptyStateView: some View {
		VStack(spacing: 20) {
			Image(systemName: "brain.head.profile")
				.font(.system(size: 48))
				.foregroundColor(.secondary)

			Text("AI Terminal Assistant")
				.font(.title2)
				.fontWeight(.semibold)

			Text("Ask questions about commands, get debugging help, or explain terminal output.")
				.font(.subheadline)
				.foregroundColor(.secondary)
				.multilineTextAlignment(.center)
				.padding(.horizontal, 32)

			if aiController.apiKey.isEmpty {
				Button("Configure API Key") {
					showingSettings = true
				}
				.buttonStyle(.borderedProminent)
			}
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.padding(.top, 60)
	}

	// MARK: - Loading

	private var loadingIndicator: some View {
		HStack(spacing: 8) {
			ProgressView()
				.scaleEffect(0.8)
			Text("Thinking...")
				.font(.caption)
				.foregroundColor(.secondary)
		}
		.padding(.vertical, 8)
	}

	// MARK: - Input Bar

	private var aiInputBar: some View {
		VStack(spacing: 0) {
			Divider()

			HStack(spacing: 12) {
				// Context button
				Button {
					terminalContext = nil
				} label: {
					Image(systemName: terminalContext != nil ? "terminal.fill" : "terminal")
						.foregroundColor(terminalContext != nil ? .blue : .secondary)
				}
				.help(terminalContext != nil ? "Terminal context attached" : "Attach terminal context")

				TextField("Ask AI anything...", text: $inputText, axis: .vertical)
					.lineLimit(1...5)
					.onSubmit {
						sendMessage()
					}

				if aiController.isLoading {
					Button {
						aiController.cancelCurrentRequest()
					} label: {
						Image(systemName: "stop.circle.fill")
							.foregroundColor(.red)
					}
				} else {
					Button {
						sendMessage()
					} label: {
						Image(systemName: "arrow.up.circle.fill")
							.foregroundColor(inputText.isEmpty ? .gray : .blue)
					}
					.disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
				}
			}
			.padding(.horizontal, 16)
			.padding(.vertical, 10)
		}
	}

	// MARK: - Actions

	private func sendMessage() {
		let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !text.isEmpty else { return }

		aiController.sendPrompt(text, terminalContext: terminalContext)
		inputText = ""
	}
}

// MARK: - Message View

struct AIChatMessageView: View {
	let message: AIMessage
	@State private var isCopied = false

	var body: some View {
		HStack(alignment: .top, spacing: 10) {
			if message.role == .user {
				Spacer(minLength: 40)
			}

			if message.role == .assistant {
				Image(systemName: "brain.head.profile")
					.font(.system(size: 20))
					.foregroundColor(.white)
					.frame(width: 28, height: 28)
					.background(Color.blue)
					.clipShape(Circle())
			}

			VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
				Text(message.content)
					.font(.body)
					.padding(12)
					.background(message.role == .user ? Color.blue : Color(.systemGray5))
					.foregroundColor(message.role == .user ? .white : .primary)
					.cornerRadius(16)

				HStack(spacing: 8) {
					Text(message.timestamp, style: .time)
						.font(.caption2)
						.foregroundColor(.secondary)

					Button {
						UIPasteboard.general.string = message.content
						withAnimation { isCopied = true }
						DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
							withAnimation { isCopied = false }
						}
					} label: {
						HStack(spacing: 2) {
							Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
							if isCopied {
								Text("Copied")
							}
						}
						.font(.caption2)
						.foregroundColor(.secondary)
					}
				}
			}

			if message.role == .assistant {
				Spacer(minLength: 40)
			}
		}
	}
}

// MARK: - Preview

struct AIChatView_Previews: PreviewProvider {
	static var previews: some View {
		AIChatView()
	}
}
