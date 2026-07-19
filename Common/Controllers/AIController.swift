//
//  AIController.swift
//  NewTerm
//
//  AI Integration for terminal assistant
//

import Foundation
import Combine

// MARK: - AI Provider

public enum AIProvider: String, CaseIterable, Codable {
	case openai = "OpenAI"
	case claude = "Claude"

	public var models: [String] {
		switch self {
		case .openai: return ["gpt-4o", "gpt-4o-mini", "gpt-4-turbo", "gpt-3.5-turbo"]
		case .claude: return ["claude-sonnet-4-20250514", "claude-3-5-sonnet-20241022", "claude-3-haiku-20240307"]
		}
	}

	public var defaultModel: String {
		models.first ?? ""
	}

	public var apiEndpoint: String {
		switch self {
		case .openai: return "https://api.openai.com/v1/chat/completions"
		case .claude: return "https://api.anthropic.com/v1/messages"
		}
	}
}

// MARK: - AI Message

public struct AIMessage: Identifiable, Codable {
	public let id: UUID
	public let role: AIRole
	public let content: String
	public let timestamp: Date

	public init(role: AIRole, content: String) {
		self.id = UUID()
		self.role = role
		self.content = content
		self.timestamp = Date()
	}
}

public enum AIRole: String, Codable {
	case user
	case assistant
	case system
}

// MARK: - AI Controller

public class AIController: ObservableObject {

	public static let shared = AIController()

	@Published public var messages: [AIMessage] = []
	@Published public var isLoading = false
	@Published public var lastError: String?

	private var currentTask: Task<Void, Never>?

	// MARK: - Settings

	public var provider: AIProvider {
		get {
			if let raw = UserDefaults.standard.string(forKey: "aiProvider"),
				 let p = AIProvider(rawValue: raw) {
				return p
			}
			return .openai
		}
		set {
			UserDefaults.standard.set(newValue.rawValue, forKey: "aiProvider")
			objectWillChange.send()
		}
	}

	public var apiKey: String {
		get { UserDefaults.standard.string(forKey: "aiApiKey") ?? "" }
		set {
			UserDefaults.standard.set(newValue, forKey: "aiApiKey")
			objectWillChange.send()
		}
	}

	public var model: String {
		get { UserDefaults.standard.string(forKey: "aiModel") ?? provider.defaultModel }
		set {
			UserDefaults.standard.set(newValue, forKey: "aiModel")
			objectWillChange.send()
		}
	}

	public var isEnabled: Bool {
		get { UserDefaults.standard.bool(forKey: "aiEnabled") }
		set {
			UserDefaults.standard.set(newValue, forKey: "aiEnabled")
			objectWillChange.send()
		}
	}

	public var maxTokens: Int {
		get { UserDefaults.standard.integer(forKey: "aiMaxTokens") == 0 ? 2048 : UserDefaults.standard.integer(forKey: "aiMaxTokens") }
		set {
			UserDefaults.standard.set(newValue, forKey: "aiMaxTokens")
			objectWillChange.send()
		}
	}

	// MARK: - Init

	private init() {}

	// MARK: - Send Prompt

	public func sendPrompt(_ prompt: String, terminalContext: String? = nil) {
		guard !apiKey.isEmpty else {
			lastError = "API key not configured"
			return
		}

		let userMessage = AIMessage(role: .user, content: prompt)
		DispatchQueue.main.async {
			self.messages.append(userMessage)
			self.isLoading = true
			self.lastError = nil
		}

		currentTask?.cancel()
		currentTask = Task { @MainActor in
			do {
				var systemPrompt = "You are a terminal assistant integrated into NewTerm iOS app. Help with commands, debugging, shell scripting, and explanations. Be concise and practical. Format code with markdown."

				if let context = terminalContext, !context.isEmpty {
					let truncatedContext = String(context.prefix(3000))
					systemPrompt += "\n\nCurrent terminal output:\n```\n\(truncatedContext)\n```"
				}

				let response = try await performAPICall(prompt: prompt, systemPrompt: systemPrompt)

				if !Task.isCancelled {
					let assistantMessage = AIMessage(role: .assistant, content: response)
					self.messages.append(assistantMessage)
				}
			} catch is CancellationError {
				// Cancelled, ignore
			} catch {
				if !Task.isCancelled {
					self.lastError = error.localizedDescription
					let errorMessage = AIMessage(role: .assistant, content: "Error: \(error.localizedDescription)")
					self.messages.append(errorMessage)
				}
			}
			self.isLoading = false
		}
	}

	public func cancelCurrentRequest() {
		currentTask?.cancel()
		DispatchQueue.main.async {
			self.isLoading = false
		}
	}

	// MARK: - API Calls

	private func performAPICall(prompt: String, systemPrompt: String) async throws -> String {
		switch provider {
		case .openai:
			return try await callOpenAI(prompt: prompt, systemPrompt: systemPrompt)
		case .claude:
			return try await callClaude(prompt: prompt, systemPrompt: systemPrompt)
		}
	}

	private func callOpenAI(prompt: String, systemPrompt: String) async throws -> String {
		let url = URL(string: provider.apiEndpoint)!
		var request = URLRequest(url: url)
		request.httpMethod = "POST"
		request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
		request.addValue("application/json", forHTTPHeaderField: "Content-Type")
		request.timeoutInterval = 60

		// Include recent conversation history (last 10 messages)
		var apiMessages: [[String: String]] = [
			["role": "system", "content": systemPrompt]
		]

		let recentMessages = Array(messages.suffix(10))
		for msg in recentMessages {
			apiMessages.append(["role": msg.role.rawValue, "content": msg.content])
		}
		apiMessages.append(["role": "user", "content": prompt])

		let body: [String: Any] = [
			"model": model,
			"messages": apiMessages,
			"max_tokens": maxTokens,
			"temperature": 0.7
		]
		request.httpBody = try JSONSerialization.data(withJSONObject: body)

		let (data, response) = try await URLSession.shared.data(for: request)

		guard let httpResponse = response as? HTTPURLResponse else {
			throw AIError.invalidResponse
		}

		guard httpResponse.statusCode == 200 else {
			let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
			throw AIError.apiError(statusCode: httpResponse.statusCode, message: errorBody)
		}

		let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
		guard let choices = json?["choices"] as? [[String: Any]],
				let first = choices.first,
				let message = first["message"] as? [String: Any],
				let content = message["content"] as? String else {
			throw AIError.invalidResponse
		}

		return content
	}

	private func callClaude(prompt: String, systemPrompt: String) async throws -> String {
		let url = URL(string: provider.apiEndpoint)!
		var request = URLRequest(url: url)
		request.httpMethod = "POST"
		request.addValue(apiKey, forHTTPHeaderField: "x-api-key")
		request.addValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
		request.addValue("application/json", forHTTPHeaderField: "Content-Type")
		request.timeoutInterval = 60

		// Build conversation history for Claude
		var claudeMessages: [[String: Any]] = []
		let recentMessages = Array(messages.suffix(10))
		for msg in recentMessages {
			if msg.role != .system {
				claudeMessages.append(["role": msg.role.rawValue, "content": msg.content])
			}
		}
		claudeMessages.append(["role": "user", "content": prompt])

		let body: [String: Any] = [
			"model": model,
			"max_tokens": maxTokens,
			"system": systemPrompt,
			"messages": claudeMessages
		]
		request.httpBody = try JSONSerialization.data(withJSONObject: body)

		let (data, response) = try await URLSession.shared.data(for: request)

		guard let httpResponse = response as? HTTPURLResponse else {
			throw AIError.invalidResponse
		}

		guard httpResponse.statusCode == 200 else {
			let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
			throw AIError.apiError(statusCode: httpResponse.statusCode, message: errorBody)
		}

		let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
		guard let content = json?["content"] as? [[String: Any]],
				let first = content.first,
				let text = first["text"] as? String else {
			throw AIError.invalidResponse
		}

		return text
	}

	// MARK: - Management

	public func clearHistory() {
		DispatchQueue.main.async {
			self.messages.removeAll()
		}
	}

	public func deleteMessage(id: UUID) {
		DispatchQueue.main.async {
			self.messages.removeAll { $0.id == id }
		}
	}
}

// MARK: - Errors

public enum AIError: LocalizedError {
	case invalidResponse
	case apiError(statusCode: Int, message: String)
	case noAPIKey

	public var errorDescription: String? {
		switch self {
		case .invalidResponse:
			return "Invalid response from AI service"
		case .apiError(let code, let msg):
			return "API Error (\(code)): \(msg)"
		case .noAPIKey:
			return "API key not configured"
		}
	}
}
