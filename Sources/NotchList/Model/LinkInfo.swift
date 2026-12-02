import AppKit
import Foundation

struct LinkInfo {
    let label: String
    let icon: String
    let isClaude: Bool
    let fallbackTitle: String

    init(_ link: String) {
        let url = URL(string: link)
        let host = (url?.host ?? "").replacingOccurrences(of: "www.", with: "")
        let parts = url?.pathComponents.filter { $0 != "/" } ?? []

        if url?.scheme == "claude" || host == "claude.ai" {
            label = "Claude"; icon = "sparkle"; isClaude = true
            fallbackTitle = host == "code" ? "Claude session" : "Claude chat"
        } else if host.hasSuffix("atlassian.net"), let i = parts.firstIndex(of: "browse"), i + 1 < parts.count {
            label = parts[i + 1]; icon = "ticket"; isClaude = false; fallbackTitle = parts[i + 1]
        } else if host == "github.com", parts.count >= 4, parts[2] == "pull" || parts[2] == "issues" {
            label = "\(parts[1])#\(parts[3])"
            icon = parts[2] == "pull" ? "arrow.triangle.pull" : "smallcircle.filled.circle"
            isClaude = false; fallbackTitle = label
        } else if host.hasSuffix("slack.com") {
            label = "Slack"; icon = "number"; isClaude = false; fallbackTitle = "Slack thread"
        } else if host == "docs.google.com" {
            label = "Doc"; icon = "doc.text"; isClaude = false; fallbackTitle = "Google doc"
        } else if host.hasSuffix("figma.com") {
            label = "Figma"; icon = "square.on.circle"; isClaude = false; fallbackTitle = "Figma file"
        } else {
            let name = host.isEmpty ? (url?.scheme ?? "link") : host
            label = name; icon = "link"; isClaude = false; fallbackTitle = name
        }
    }

    static func open(_ link: String, inBrowser: Bool = false) {
        guard var comps = URLComponents(string: link) else { return }
        if !inBrowser, comps.host == "claude.ai", comps.scheme == "https",
           let probe = URL(string: "claude://claude.ai"),
           NSWorkspace.shared.urlForApplication(toOpen: probe) != nil {
            comps.scheme = "claude"
        }
        if let url = comps.url { NSWorkspace.shared.open(url) }
    }
}
