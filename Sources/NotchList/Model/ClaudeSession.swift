import Foundation

struct ClaudeSession: Identifiable, Equatable {
    let id: String
    let title: String
    let lastActivity: Double

    var link: String { "claude://code/continue?session=\(id)" }

    static var defaultRoot: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Claude/claude-code-sessions", isDirectory: true)
    }

    private static let queue = DispatchQueue(label: "local.notchlist.sessions", qos: .userInitiated)
    private static var cache: [URL: (modified: Date, session: ClaudeSession?)] = [:]

    static func loadRecent(limit: Int = 15, completion: @escaping ([ClaudeSession]) -> Void) {
        queue.async {
            let sessions = recent(in: defaultRoot, limit: limit)
            DispatchQueue.main.async { completion(sessions) }
        }
    }

    static func recent(in root: URL, limit: Int = 15) -> [ClaudeSession] {
        guard let walker = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.contentModificationDateKey]) else { return [] }

        var files: [(url: URL, modified: Date)] = []
        for case let url as URL in walker
        where url.lastPathComponent.hasPrefix("local_") && url.pathExtension == "json" {
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?
                .contentModificationDate ?? .distantPast
            files.append((url, modified))
        }
        files.sort { $0.modified > $1.modified }

        let sessions = files.prefix(limit * 2).compactMap { file -> ClaudeSession? in
            if let hit = cache[file.url], hit.modified == file.modified { return hit.session }
            let session = read(file.url)
            cache[file.url] = (file.modified, session)
            return session
        }
        return Array(sessions.sorted { $0.lastActivity > $1.lastActivity }.prefix(limit))
    }

    private static func read(_ url: URL) -> ClaudeSession? {
        guard let data = try? Data(contentsOf: url),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let id = obj["sessionId"] as? String,
              obj["isArchived"] as? Bool != true else { return nil }
        let title = (obj["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ClaudeSession(
            id: id,
            title: title.isEmpty ? "Untitled session" : title,
            lastActivity: obj["lastActivityAt"] as? Double ?? 0)
    }
}
