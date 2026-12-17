import Foundation

public enum Agent: String, Sendable { case claude = "Claude", codex = "Codex" }

public enum State: Equatable, Sendable {
    case needsYou(String), working, shell, idle
    /// Sort order: what wants attention goes first.
    public var rank: Int {
        switch self {
        case .needsYou: 0
        case .working: 1
        case .shell: 2
        case .idle: 3
        }
    }
    public var label: String {
        switch self {
        case .needsYou(let why): "Needs you: \(why)"
        case .working: "Working"
        case .shell: "Background shell"
        case .idle: "Idle"
        }
    }
}

public struct Line: Equatable, Sendable {
    public enum Kind: Sendable { case you, agent, tool }
    public let kind: Kind
    public let text: String
    public init(_ kind: Kind, _ text: String) {
        self.kind = kind
        let flat = text.split(whereSeparator: \.isNewline).joined(separator: " ")
        self.text = String(flat.prefix(220))
    }
}

public struct Session: Identifiable, Equatable, Sendable {
    public let id: String
    public let agent: Agent
    public let title: String
    public let folder: String
    public let inTerminal: Bool
    public let state: State
    public let updated: Date
    public let lines: [Line]
}
