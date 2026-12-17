import Foundation

/// Re-parses a transcript only when its size or date changes.
final class Cache<Value>: @unchecked Sendable {
    private var entries: [String: (stamp: String, value: Value)] = [:]
    private let lock = NSLock()

    func value(for url: URL, make: () -> Value) -> Value {
        let info = try? FileManager.default.attributesOfItem(atPath: url.path)
        let stamp = "\(info?[.size] ?? 0) \((info?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
        lock.lock(); defer { lock.unlock() }
        if let hit = entries[url.path], hit.stamp == stamp { return hit.value }
        let fresh = make()
        entries[url.path] = (stamp, fresh)
        return fresh
    }
}

enum Files {
    /// Last `bytes` of a file as JSON objects, one per line. A cut-off first line is dropped.
    static func tail(_ url: URL, bytes: UInt64 = 1_500_000) -> [[String: Any]] {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return [] }
        defer { try? handle.close() }
        let size = (try? handle.seekToEnd()) ?? 0
        let start = size > bytes ? size - bytes : 0
        try? handle.seek(toOffset: start)
        guard let data = try? handle.readToEnd() else { return [] }
        var rows = data.split(separator: UInt8(ascii: "\n"))
        if start > 0, !rows.isEmpty { rows.removeFirst() }
        return rows.compactMap { try? JSONSerialization.jsonObject(with: Data($0)) as? [String: Any] }
    }

    static func modified(_ url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }
}
