//
//  TUITool.swift
//  NewTerm
//
//  Built-in TUI tool definitions and launcher
//

import Foundation

// MARK: - TUI Tool Definition

public struct TUITool: Identifiable, Codable {
	public let id: UUID
	public let name: String
	public let displayName: String
	public let description: String
	public let command: String
	public let category: TUICategory
	public let icon: String
	public let installCommand: String?
	public let isInstalled: Bool
	public let homepage: String?
	public let version: String?

	public init(
		name: String,
		displayName: String,
		description: String,
		command: String,
		category: TUICategory,
		icon: String,
		installCommand: String? = nil,
		isInstalled: Bool = false,
		homepage: String? = nil,
		version: String? = nil
	) {
		self.id = UUID()
		self.name = name
		self.displayName = displayName
		self.description = description
		self.command = command
		self.category = category
		self.icon = icon
		self.installCommand = installCommand
		self.isInstalled = isInstalled
		self.homepage = homepage
		self.version = version
	}
}

// MARK: - TUI Category

public enum TUICategory: String, CaseIterable, Codable {
	case git = "Git"
	case docker = "Docker"
	case files = "Files"
	case system = "System"
	case development = "Development"
	case productivity = "Productivity"

	public var icon: String {
		switch self {
		case .git: return "arrow.triangle.branch"
		case .docker: return "shippingbox"
		case .files: return "folder"
		case .system: return "cpu"
		case .development: return "wrench.and.screwdriver"
		case .productivity: return "checkmark.circle"
		}
	}
}

// MARK: - Built-in TUI Tools

public struct TUIToolRegistry {

	public static let builtInTools: [TUITool] = [
		// Git Tools
		TUITool(
			name: "lazygit",
			displayName: "LazyGit",
			description: "Interactive git client with terminal UI",
			command: "lazygit",
			category: .git,
			icon: "arrow.triangle.branch",
			installCommand: "brew install lazygit || curl -s https://raw.githubusercontent.com/jesseduffield/lazygit/master/install_update_linux | bash",
			homepage: "https://github.com/jesseduffield/lazygit"
		),

		TUITool(
			name: "delta",
			displayName: "Delta",
			description: "Better git diffs with syntax highlighting",
			command: "delta",
			category: .git,
			icon: "arrow.left.arrow.right",
			installCommand: "brew install git-delta || cargo install git-delta",
			homepage: "https://github.com/dandavison/delta"
		),

		TUITool(
			name: "gitui",
			displayName: "GitUI",
			description: "Fast terminal UI for git",
			command: "gitui",
			category: .git,
			icon: "arrow.triangle.branch.circle",
			installCommand: "brew install gitui || cargo install gitui",
			homepage: "https://github.com/extrawurst/gitui"
		),

		// File Tools
		TUITool(
			name: "yazi",
			displayName: "Yazi",
			description: "Blazing fast terminal file manager",
			command: "yazi",
			category: .files,
			icon: "folder.fill",
			installCommand: "brew install yazi || cargo install --git https://github.com/sxyazi/yazi.git yazi",
			homepage: "https://github.com/sxyazi/yazi"
		),

		TUITool(
			name: "ranger",
			displayName: "Ranger",
			description: "Vim-inspired file manager",
			command: "ranger",
			category: .files,
			icon: "folder.fill",
			installCommand: "brew install ranger || pip3 install ranger-fm",
			homepage: "https://github.com/ranger/ranger"
		),

		TUITool(
			name: "lf",
			displayName: "lf",
			description: "Terminal file manager that lists files",
			command: "lf",
			category: .files,
			icon: "folder.fill",
			installCommand: "brew install lf || go install github.com/gokcehan/lf@latest",
			homepage: "https://github.com/gokcehan/lf"
		),

		// System Tools
		TUITool(
			name: "btop",
			displayName: "btop",
			description: "Resource monitor with beautiful UI",
			command: "btop",
			category: .system,
			icon: "chart.bar.fill",
			installCommand: "brew install btop || apt install btop",
			homepage: "https://github.com/aristocratos/btop"
		),

		TUITool(
			name: "bottom",
			displayName: "Bottom",
			description: "Cross-platform process/system monitor",
			command: "btm",
			category: .system,
			icon: "chart.bar.fill",
			installCommand: "brew install bottom || cargo install bottom",
			homepage: "https://github.com/ClementTsang/bottom"
		),

		TUITool(
			name: "ncdu",
			displayName: "ncdu",
			description: "NCurses disk usage analyzer",
			command: "ncdu",
			category: .system,
			icon: "internaldrive",
			installCommand: "brew install ncdu || apt install ncdu",
			homepage: "https://dev.yorhel.nl/ncdu"
		),

		TUITool(
			name: "duf",
			displayName: "duf",
			description: "Better df alternative",
			command: "duf",
			category: .system,
			icon: "internaldrive",
			installCommand: "brew install duf || go install github.com/muesli/duf@latest",
			homepage: "https://github.com/muesli/duf"
		),

		TUITool(
			name: "fastfetch",
			displayName: "Fastfetch",
			description: "Fast system information tool",
			command: "fastfetch",
			category: .system,
			icon: "info.circle",
			installCommand: "brew install fastfetch || apt install fastfetch",
			homepage: "https://github.com/fastfetch-cli/fastfetch"
		),

		// Development Tools
		TUITool(
			name: "bat",
			displayName: "Bat",
			description: "Cat clone with syntax highlighting",
			command: "bat",
			category: .development,
			icon: "doc.text",
			installCommand: "brew install bat || apt install bat",
			homepage: "https://github.com/sharkdp/bat"
		),

		TUITool(
			name: "glow",
			displayName: "Glow",
			description: "Render markdown in terminal",
			command: "glow",
			category: .development,
			icon: "doc.richtext",
			installCommand: "brew install glow || apt install glow",
			homepage: "https://github.com/charmbracelet/glow"
		),

		TUITool(
			name: "fx",
			displayName: "fx",
			description: "Terminal JSON viewer",
			command: "fx",
			category: .development,
			icon: "doc.plaintext",
			installCommand: "brew install fx || npm install -g fx",
			homepage: "https://github.com/antonmedv/fx"
		),

		TUITool(
			name: "jq",
			displayName: "jq",
			description: "Command-line JSON processor",
			command: "jq",
			category: .development,
			icon: "doc.plaintext",
			installCommand: "brew install jq || apt install jq",
			homepage: "https://github.com/jqlang/jq"
		),

		TUITool(
			name: "httpie",
			displayName: "HTTPie",
			description: "HTTP client for the API era",
			command: "http",
			category: .development,
			icon: "network",
			installCommand: "brew install httpie || pip3 install httpie",
			homepage: "https://github.com/httpie/cli"
		),

		// Productivity Tools
		TUITool(
			name: "fzf",
			displayName: "fzf",
			description: "Fuzzy finder for everything",
			command: "fzf",
			category: .productivity,
			icon: "magnifyingglass",
			installCommand: "brew install fzf || apt install fzf",
			homepage: "https://github.com/junegunn/fzf"
		),

		TUITool(
			name: "navi",
			displayName: "Navi",
			description: "Interactive cheatsheet tool",
			command: "navi",
			category: .productivity,
			icon: "book",
			installCommand: "brew install navi || cargo install navi",
			homepage: "https://github.com/denisidoro/navi"
		),

		TUITool(
			name: "atuin",
			displayName: "Atuin",
			description: "Sync, search and backup shell history",
			command: "atuin",
			category: .productivity,
			icon: "clock.arrow.circlepath",
			installCommand: "brew install atuin || curl --proto '=https' --tlsv1.2 -sSf https://setup.atuin.sh | sh",
			homepage: "https://github.com/atuinsh/atuin"
		),

		TUITool(
			name: "tldr",
			displayName: "tldr",
			description: "Simplified man pages",
			command: "tldr",
			category: .productivity,
			icon: "questionmark.circle",
			installCommand: "brew install tldr || npm install -g tldr",
			homepage: "https://github.com/tldr-pages/tldr"
		)
	]

	// MARK: - Tool Lookup

	public static func tool(named name: String) -> TUITool? {
		builtInTools.first { $0.name == name }
	}

	public static func tools(in category: TUICategory) -> [TUITool] {
		builtInTools.filter { $0.category == category }
	}

	// MARK: - Check Installation

	public static func checkInstallationStatus() -> [TUITool] {
		builtInTools.map { tool in
			var updatedTool = tool
			let isInstalled = checkIfInstalled(tool.command)
			return TUITool(
				name: tool.name,
				displayName: tool.displayName,
				description: tool.description,
				command: tool.command,
				category: tool.category,
				icon: tool.icon,
				installCommand: tool.installCommand,
				isInstalled: isInstalled,
				homepage: tool.homepage,
				version: tool.version
			)
		}
	}

	private static func checkIfInstalled(_ command: String) -> Bool {
		// This would need to be implemented with a shell check
		// For now, return false as placeholder
		return false
	}
}
