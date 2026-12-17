import Foundation

public struct ClaudeSource {
    private static let cache = Cache<[Line]>()
    let root: URL
    public init(root: URL = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".claude")) {
        self.root = root
    }

    static func state(status: String?, waitingFor: String?) -> State {
        switch status {
        case "waiting": .needsYou(waitingFor ?? "waiting")
        case "busy": .working
        case "shell": .shell
        default: .idle
        }
    }

    static func lines(_ rows: [[String: Any]]) -> [Line] {
        var out: [Line] = []
        for row in rows {
            guard let type = row["type"] as? String, type == "user" || type == "assistant",
                  row["isSidechain"] as? Bool != true, row["isMeta"] as? Bool != true,
                  let message = row["message"] as? [String: Any] else { continue }
            let blocks = (message["content"] as? [[String: Any]])
                ?? (message["content"] as? String).map { [["type": "text", "text": $0]] } ?? []
            for block in blocks {
                if block["type"] as? String == "text", let text = block["text"] as? String,
                   !text.isEmpty, !text.hasPrefix("<") {
                    out.append(Line(type == "user" ? .you : .agent, text))
                } else if block["type"] as? String == "tool_use", let name = block["name"] as? String {
                    let input = block["input"] as? [String: Any] ?? [:]
                    let detail = ["description", "file_path", "command", "query"]
                        .lazy.compactMap { input[$0] as? String }.first ?? ""
                    out.append(Line(.tool, detail.isEmpty ? name : "\(name): \(detail)"))
                }
            }
        }
        return Array(out.suffix(5))
    }

    private func transcript(id: String, cwd: String) -> URL? {
        let projects = root.appending(path: "projects")
        let slug = String(cwd.map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
        let direct = projects.appending(path: "\(slug)/\(id).jsonl")
        if FileManager.default.fileExists(atPath: direct.path) { return direct }
        let folders = (try? FileManager.default.contentsOfDirectory(at: projects, includingPropertiesForKeys: nil)) ?? []
        return folders.map { $0.appending(path: "\(id).jsonl") }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    public func sessions() -> [Session] {
        let folder = root.appending(path: "sessions")
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        // Only *.json: the .key files next to them are never opened.
        return files.filter { $0.pathExtension == "json" }.compactMap { file in
            guard let data = try? Data(contentsOf: file),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  json["kind"] as? String == "interactive",
                  let pid = json["pid"] as? Int, kill(pid_t(pid), 0) == 0,
                  let id = json["sessionId"] as? String else { return nil }
            let cwd = json["cwd"] as? String ?? ""
            let ms = (json["statusUpdatedAt"] ?? json["updatedAt"]) as? Double ?? 0
            return Session(
                id: id, agent: .claude,
                title: json["name"] as? String ?? (cwd as NSString).lastPathComponent,
                folder: (cwd as NSString).lastPathComponent,
                inTerminal: json["entrypoint"] as? String == "cli",
                state: Self.state(status: json["status"] as? String, waitingFor: json["waitingFor"] as? String),
                updated: Date(timeIntervalSince1970: ms / 1000),
                lines: transcript(id: id, cwd: cwd).map { url in
                    Self.cache.value(for: url) { Self.lines(Files.tail(url, bytes: 300_000)) }
                } ?? [])
        }
    }
}
