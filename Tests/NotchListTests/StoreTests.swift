import Foundation
import Testing
@testable import NotchList

private func tempFile() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("notchlist-tests-\(UUID().uuidString)", isDirectory: true)
        .appendingPathComponent("items.json")
}

@Suite struct ParseTests {
    @Test func plainText() {
        let parsed = Store.parse("  ship the   release notes ")
        #expect(parsed.text == "ship the release notes")
        #expect(parsed.links.isEmpty)
    }

    @Test func textWithLink() {
        let parsed = Store.parse("review PR https://github.com/acme/api/pull/42 today")
        #expect(parsed.text == "review PR today")
        #expect(parsed.links == ["https://github.com/acme/api/pull/42"])
    }

    @Test func customSchemeAndDuplicates() {
        let link = "claude://code/continue?session=local_abc"
        let parsed = Store.parse("\(link) \(link)")
        #expect(parsed.text.isEmpty)
        #expect(parsed.links == [link])
    }
}

@Suite struct LinkInfoTests {
    @Test func jira() {
        let info = LinkInfo("https://acme.atlassian.net/browse/MKT-123")
        #expect(info.label == "MKT-123")
        #expect(!info.isClaude)
    }

    @Test func githubPull() {
        #expect(LinkInfo("https://github.com/acme/api/pull/42").label == "api#42")
    }

    @Test func claudeLinks() {
        #expect(LinkInfo("https://claude.ai/chat/abc").isClaude)
        let session = LinkInfo("claude://code/continue?session=local_abc")
        #expect(session.isClaude)
        #expect(session.fallbackTitle == "Claude session")
    }

    @Test func unknownHost() {
        #expect(LinkInfo("https://www.example.com/a/b").label == "example.com")
    }
}

@Suite struct StoreTests {
    @Test func addKeepsOpenItemsAboveDone() {
        let store = Store(fileURL: tempFile())
        store.add("first")
        store.add("second")
        store.toggleDone(store.items[0].id)
        store.add("third")
        #expect(store.items.map(\.text) == ["second", "third", "first"])
        #expect(store.openCount == 2)
    }

    @Test func linkOnlyItemGetsATitle() {
        let store = Store(fileURL: tempFile())
        store.add("https://acme.atlassian.net/browse/AM-9")
        #expect(store.items.first?.text == "AM-9")
    }

    @Test func addWithSessionLink() {
        let store = Store(fileURL: tempFile())
        store.add("fix login", link: "claude://code/continue?session=local_abc")
        #expect(store.items.first?.links == ["claude://code/continue?session=local_abc"])
    }

    @Test func moveReorders() {
        let store = Store(fileURL: tempFile())
        ["a", "b", "c"].forEach { store.add($0) }
        store.move(store.items[0].id, onto: store.items[2].id)
        #expect(store.items.map(\.text) == ["b", "c", "a"])
        store.move(store.items[2].id, onto: store.items[0].id)
        #expect(store.items.map(\.text) == ["a", "b", "c"])
    }

    @Test func persistsAcrossInstances() {
        let file = tempFile()
        Store(fileURL: file).add("remember me https://example.com")
        let reloaded = Store(fileURL: file)
        #expect(reloaded.items.map(\.text) == ["remember me"])
        #expect(reloaded.items.first?.links == ["https://example.com"])
    }

    @Test func unreadableFileIsBackedUpNotOverwritten() throws {
        let file = tempFile()
        let dir = file.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: file)

        let store = Store(fileURL: file)
        #expect(store.items.isEmpty)
        store.add("new item")

        let backups = try FileManager.default.contentsOfDirectory(atPath: dir.path)
            .filter { $0.hasPrefix("items.unreadable-") }
        #expect(backups.count == 1)
        let kept = try String(contentsOf: dir.appendingPathComponent(backups[0]), encoding: .utf8)
        #expect(kept == "not json")
    }
}

@Suite struct ClaudeSessionTests {
    @Test func readsRecentUnarchivedSessions() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("notchlist-sessions-\(UUID().uuidString)", isDirectory: true)
        let dir = root.appendingPathComponent("a/b", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        func write(_ id: String, _ title: String, _ at: Int, archived: Bool = false) throws {
            let obj: [String: Any] = [
                "sessionId": id, "title": title, "lastActivityAt": at, "isArchived": archived,
            ]
            try JSONSerialization.data(withJSONObject: obj)
                .write(to: dir.appendingPathComponent("\(id).json"))
        }
        try write("local_old", "Old", 100)
        try write("local_new", "New", 300)
        try write("local_gone", "Archived", 200, archived: true)
        try Data("{}".utf8).write(to: dir.appendingPathComponent("other.json"))

        let sessions = ClaudeSession.recent(in: root)
        #expect(sessions.map(\.id) == ["local_new", "local_old"])
        #expect(sessions.first?.link == "claude://code/continue?session=local_new")
    }
}
