//
//  AISettingsView.swift
//  NewTerm
//
//  AI Configuration settings
//

import SwiftUI
import NewTermCommon

struct AISettingsView: View {

	@StateObject private var aiController = AIController.shared
	@Environment(\.dismiss) private var dismiss

	@State private var apiKeyInput = ""
	@State private var selectedProvider: AIProvider = .openai
	@State private var selectedModel = ""
	@State private var showAPIKey = false

	var body: some View {
		NavigationStack {
			Form {
				// Provider
				Section {
					Picker("AI Provider", selection: $selectedProvider) {
						ForEach(AIProvider.allCases, id: \.self) { provider in
							Text(provider.rawValue).tag(provider)
						}
					}
					.onChange(of: selectedProvider) { newValue in
						aiController.provider = newValue
						if !newValue.models.contains(selectedModel) {
							selectedModel = newValue.defaultModel
							aiController.model = selectedModel
						}
					}

					Picker("Model", selection: $selectedModel) {
						ForEach(selectedProvider.models, id: \.self) { model in
							Text(model).tag(model)
						}
					}
					.onChange(of: selectedModel) { newValue in
						aiController.model = newValue
					}
				} header: {
					Text("Provider")
				} footer: {
					Text("Select your AI provider and model. Different providers have different capabilities and costs.")
				}

				// API Key
				Section {
					HStack {
						if showAPIKey {
							TextField("API Key", text: $apiKeyInput)
								.textInputAutocapitalization(.never)
								.autocorrectionDisabled()
								.font(.body.monospaced())
						} else {
							SecureField("API Key", text: $apiKeyInput)
								.textInputAutocapitalization(.never)
								.autocorrectionDisabled()
						}

						Button {
							showAPIKey.toggle()
						} label: {
							Image(systemName: showAPIKey ? "eye.slash" : "eye")
								.foregroundColor(.secondary)
						}
					}

					Button("Save API Key") {
						aiController.apiKey = apiKeyInput
					}
					.disabled(apiKeyInput.isEmpty)
				} header: {
					Text("API Key")
				} footer: {
					VStack(alignment: .leading, spacing: 4) {
						Text("Your API key is stored locally on device and never shared.")
						Text("Get your key from:")
							.fontWeight(.semibold)
						if selectedProvider == .openai {
							Text("• platform.openai.com/api-keys")
						} else {
							Text("• console.anthropic.com/settings/keys")
						}
					}
					.font(.caption)
				}

				// Advanced
				Section("Advanced") {
					HStack {
						Text("Max Tokens")
						Spacer()
						TextField("2048", value: Binding(
							get: { aiController.maxTokens },
							set: { aiController.maxTokens = $0 }
						), format: .number)
							.keyboardType(.numberPad)
							.frame(width: 80)
							.multilineTextAlignment(.trailing)
					}
				}

				// Test Connection
				Section {
					Button {
						testConnection()
					} label: {
						HStack {
							Text("Test Connection")
							Spacer()
							Image(systemName: "arrow.right.circle")
						}
					}
					.disabled(aiController.apiKey.isEmpty)
				}
			}
			.navigationTitle("AI Settings")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .navigationBarTrailing) {
					Button("Done") {
						dismiss()
					}
				}
			}
			.onAppear {
				selectedProvider = aiController.provider
				selectedModel = aiController.model
				apiKeyInput = aiController.apiKey
			}
		}
	}

	private func testConnection() {
		aiController.apiKey = apiKeyInput
		aiController.provider = selectedProvider
		aiController.model = selectedModel
		aiController.sendPrompt("Hello, respond with just 'Connection successful!' to confirm the API is working.")
	}
}

// MARK: - Preview

struct AISettingsView_Previews: PreviewProvider {
	static var previews: some View {
		AISettingsView()
	}
}
