import SwiftUI
import PerchCore

@MainActor
final class Store: ObservableObject {
    @Published var sessions: [Session] = []

    init() {
        Task { [weak self] in
            while !Task.isCancelled {
                let found = await Task.detached(priority: .utility) { Store.load() }.value
                if self?.sessions != found { self?.sessions = found }
                try? await Task.sleep(for: .seconds(1.5))
            }
        }
    }

    nonisolated static func load() -> [Session] {
        (ClaudeSource().sessions() + CodexSource().sessions())
            .sorted { ($0.state.rank, $1.updated) < ($1.state.rank, $0.updated) }
    }
}

enum Logo {
    static let claude = app("com.anthropic.claudefordesktop", fallback: "/Applications/Claude.app")
    static let codex = NSImage(contentsOfFile: "/Applications/ChatGPT.app/Contents/Resources/icon-codex-dark-color.png")
        ?? app("com.openai.codex", fallback: "/Applications/ChatGPT.app")

    static func image(_ agent: Agent, size: CGFloat) -> NSImage {
        let source = agent == .claude ? claude : codex
        let copy = source.copy() as! NSImage
        copy.size = NSSize(width: size, height: size)
        return copy
    }

    private static func app(_ id: String, fallback: String) -> NSImage {
        let path = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.path ?? fallback
        return NSWorkspace.shared.icon(forFile: path)
    }
}

struct MenuLabel: View {
    @ObservedObject var store: Store
    var body: some View {
        let waiting = store.sessions.filter { if case .needsYou = $0.state { true } else { false } }
        if let first = waiting.first {
            Image(nsImage: Logo.image(first.agent, size: 18))
            Text("\(waiting.count)")
        } else {
            Image(systemName: store.sessions.contains { $0.state == .working } ? "bird.fill" : "bird")
        }
    }
}

@main
struct PerchApp: App {
    @StateObject private var store = Store()

    init() {
        // `Perch --dump` prints what the app sees (no message text) and exits.
        if CommandLine.arguments.contains("--dump") {
            // Add --all to include Codex threads from the last 30 days.
            let found = CommandLine.arguments.contains("--all")
                ? CodexSource(liveWindow: 30 * 86400).sessions() : Store.load()
            for s in found {
                print("\(s.agent.rawValue) | \(s.inTerminal ? "terminal" : "app") | \(s.state.label) | \(s.folder) | \(s.lines.count) lines")
            }
            exit(0)
        }
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra {
            Dropdown(store: store)
        } label: {
            MenuLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}
