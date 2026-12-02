import AppKit
import Foundation

final class Store: ObservableObject {
    @Published var items: [PriorityItem] = [] {
        didSet { save() }
    }

    private let fileURL: URL

    static var defaultFileURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("NotchList", isDirectory: true)
            .appendingPathComponent("items.json")
    }

    init(fileURL: URL = Store.defaultFileURL) {
        self.fileURL = fileURL
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let data = try? Data(contentsOf: fileURL) else { return }
        do {
            items = try JSONDecoder().decode([PriorityItem].self, from: data)
        } catch {
            let backup = fileURL.deletingLastPathComponent()
                .appendingPathComponent("items.unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            NSLog("NotchList: could not read saved list, kept a copy at \(backup.path): \(error)")
        }
    }

    var openCount: Int { items.filter { !$0.done }.count }
    var hasDone: Bool { items.contains { $0.done } }

    func add(_ raw: String, link: String? = nil) {
        var parsed = Self.parse(raw)
        if let link, !parsed.links.contains(link) { parsed.links.append(link) }
        guard !parsed.text.isEmpty || !parsed.links.isEmpty else { return }
        let text = parsed.text.isEmpty ? LinkInfo(parsed.links[0]).fallbackTitle : parsed.text
        items.insert(PriorityItem(text: text, links: parsed.links), at: firstDoneIndex)
    }

    func rename(_ id: UUID, to raw: String) {
        guard let i = index(of: id) else { return }
        let parsed = Self.parse(raw)
        if !parsed.text.isEmpty { items[i].text = parsed.text }
        for link in parsed.links where !items[i].links.contains(link) {
            items[i].links.append(link)
        }
    }

    func toggleDone(_ id: UUID) {
        guard let i = index(of: id) else { return }
        var item = items.remove(at: i)
        item.done.toggle()
        items.insert(item, at: firstDoneIndex)
    }

    func moveToTop(_ id: UUID) {
        guard let i = index(of: id) else { return }
        items.insert(items.remove(at: i), at: 0)
    }

    func move(_ id: UUID, onto target: UUID) {
        guard id != target, let from = index(of: id), let to = index(of: target) else { return }
        items.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
    }

    func attachLink(_ link: String, to id: UUID) {
        guard let i = index(of: id), !items[i].links.contains(link) else { return }
        items[i].links.append(link)
    }

    func removeLink(_ link: String, from id: UUID) {
        guard let i = index(of: id) else { return }
        items[i].links.removeAll { $0 == link }
    }

    func attachClipboardLink(to id: UUID) {
        guard let clip = NSPasteboard.general.string(forType: .string) else { return }
        for link in Self.parse(clip).links { attachLink(link, to: id) }
    }

    func clearDone() {
        items.removeAll { $0.done }
    }

    private var firstDoneIndex: Int {
        items.firstIndex { $0.done } ?? items.count
    }

    private func index(of id: UUID) -> Int? {
        items.firstIndex { $0.id == id }
    }

    private func save() {
        do {
            try JSONEncoder().encode(items).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("NotchList: could not save list: \(error)")
        }
    }

    static func parse(_ raw: String) -> (text: String, links: [String]) {
        let pattern = #"[A-Za-z][A-Za-z0-9+.\-]*://[^\s]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return (raw.trimmingCharacters(in: .whitespacesAndNewlines), [])
        }
        let ns = raw as NSString
        let range = NSRange(location: 0, length: ns.length)
        var links: [String] = []
        for match in regex.matches(in: raw, range: range) {
            let link = ns.substring(with: match.range)
            if !links.contains(link) { links.append(link) }
        }
        let text = regex.stringByReplacingMatches(in: raw, range: range, withTemplate: " ")
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        return (text, links)
    }
}
