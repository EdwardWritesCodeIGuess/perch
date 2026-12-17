import Foundation
import SQLite3

public struct CodexSource {
    private static let cache = Cache<(state: State, lines: [Line])>()
    let database: URL
    /// Codex has no pid to check, so "live" means written to this recently.
    let liveWindow: TimeInterval
    public init(database: URL = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".codex/state_5.sqlite"),
                liveWindow: TimeInterval = 2 * 3600) {
        self.database = database
        self.liveWindow = liveWindow
    }

    struct Thread { let id, rollout, cwd, title, originator: String }

    static func parse(_ rows: [[String: Any]], quietFor: TimeInterval) -> (State, [Line]) {
        var running = false, asked = false
        var lines: [Line] = []
        for row in rows {
            guard let payload = row["payload"] as? [String: Any], let type = payload["type"] as? String else { continue }
            switch type {
            case "task_started": running = true; asked = false
            case "task_complete", "turn_aborted": running = false
            case "message":
                let role = payload["role"] as? String
                guard role == "user" || role == "assistant" else { continue }
                let text = (payload["content"] as? [[String: Any]] ?? []).compactMap { $0["text"] as? String }
                    .filter { !$0.hasPrefix("<") && !$0.hasPrefix("# AGENTS.md") }.joined(separator: " ")
                guard !text.isEmpty else { continue }
                if role == "user" { asked = false }
                lines.append(Line(role == "user" ? .you : .agent, text))
            case "function_call", "custom_tool_call":
                let name = payload["name"] as? String ?? "tool"
                if name.hasPrefix("request_user_input") { asked = true }
                lines.append(Line(.tool, name))
            default: continue
            }
        }
        let state: State = asked ? .needsYou("question") : (running && quietFor < 600 ? .working : .idle)
        return (state, Array(lines.suffix(5)))
    }

    private func threads() -> [Thread] {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(database.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return [] }
        sqlite3_busy_timeout(db, 200)
        let sql = """
            SELECT id, rollout_path, cwd, COALESCE(NULLIF(name,''), title, ''), COALESCE(originator,'')
            FROM threads WHERE archived = 0 AND source != 'exec' AND thread_source IN ('user','voice_chat')
            AND updated_at > ? ORDER BY updated_at DESC LIMIT 12
            """
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return [] }
        sqlite3_bind_int64(statement, 1, Int64(Date().timeIntervalSince1970 - liveWindow))
        func text(_ column: Int32) -> String { sqlite3_column_text(statement, column).map { String(cString: $0) } ?? "" }
        var result: [Thread] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            result.append(Thread(id: text(0), rollout: text(1), cwd: text(2), title: text(3), originator: text(4)))
        }
        return result
    }

    public func sessions() -> [Session] {
        threads().compactMap { thread in
            let file = URL(filePath: thread.rollout)
            guard let written = Files.modified(file) else { return nil }
            // Cache the parsed result, not the raw rows. Staleness is applied on every read.
            let parsed = Self.cache.value(for: file) { Self.parse(Files.tail(file), quietFor: 0) }
            let lines = parsed.lines
            let state: State = parsed.state == .working && -written.timeIntervalSinceNow >= 600 ? .idle : parsed.state
            let folder = (thread.cwd as NSString).lastPathComponent
            return Session(
                id: thread.id, agent: .codex,
                title: thread.title.isEmpty ? folder : String(thread.title.prefix(60)),
                folder: folder,
                inTerminal: thread.originator.hasPrefix("codex-tui") || thread.originator.hasPrefix("codex_cli"),
                state: state, updated: written, lines: lines)
        }
    }
}
