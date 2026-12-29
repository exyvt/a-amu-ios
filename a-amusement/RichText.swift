//
//  RichText.swift
//  a-amusement
//

import Foundation

enum RichText {
    /// Turns `@username`, `#hashtag`, and `http(s)://` links into tappable links.
    /// Mentions and tags use the `aamu://` scheme.
    static func attributed(_ content: String, hidingLinks: Bool = false) -> AttributedString {
        let pattern = "(?<![A-Za-z0-9_])(?:([@#][A-Za-z0-9_]+)|(https?://\\S+))"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return AttributedString(content)
        }
        let ns = content as NSString
        var out = AttributedString()
        var last = 0
        for m in regex.matches(in: content, range: NSRange(location: 0, length: ns.length)) {
            if m.range.location > last {
                out.append(AttributedString(ns.substring(with: NSRange(location: last, length: m.range.location - last))))
            }
            if let mention = Range(m.range(at: 1), in: content), let fullRange = Range(m.range, in: content) {
                let full = String(content[fullRange])
                let token = String(content[mention])
                let symbol = String(token.prefix(1))
                let name = String(token.dropFirst())
                var run = AttributedString(full)
                let kind = symbol == "@" ? "user" : "tag"
                if let url = URL(string: "aamu://\(kind)/\(name)") {
                    run.link = url
                }
                out.append(run)
            } else if let urlRange = Range(m.range(at: 2), in: content) {
                if hidingLinks {
                    // Skip the link entirely when an embed is active.
                } else {
                    var urlText = String(content[urlRange])
                    var trailing = ""
                    while let ch = urlText.last, ".,;:!?)]}".contains(ch) {
                        trailing.insert(ch, at: trailing.startIndex)
                        urlText.removeLast()
                    }
                    var run = AttributedString(urlText)
                    if let url = URL(string: urlText) {
                        run.link = url
                    }
                    out.append(run)
                    if !trailing.isEmpty {
                        out.append(AttributedString(trailing))
                    }
                }
            }
            last = m.range.location + m.range.length
        }
        if last < ns.length {
            out.append(AttributedString(ns.substring(from: last)))
        }
        return out
    }

    /// Handles `aamu://user/<name>` and `aamu://tag/<name>` links. Returns true if handled.
    static func handle(_ url: URL, openUser: (String) -> Void, openTag: (String) -> Void) -> Bool {
        guard url.scheme == "aamu" else { return false }
        let name = url.lastPathComponent
        if url.host == "user" {
            openUser(name)
        } else if url.host == "tag" {
            openTag(name)
        }
        return true
    }

    /// Returns the first http(s) URL found in the text, if any.
    static func firstURL(in content: String) -> URL? {
        let pattern = "https?://\\S+"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let ns = content as NSString
        guard let m = regex.firstMatch(in: content, range: NSRange(location: 0, length: ns.length)) else { return nil }
        var urlText = ns.substring(with: m.range)
        while let ch = urlText.last, ".,;:!?)]}\"".contains(ch) {
            urlText.removeLast()
        }
        return URL(string: urlText)
    }
}
