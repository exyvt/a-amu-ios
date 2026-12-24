//
//  ReleaseChecker.swift
//  a-amusement
//

import Foundation
import UserNotifications

struct GitHubRelease: Decodable {
    let tag_name: String
    let name: String?
    let html_url: String
    let body: String?
    let published_at: String?

    var title: String {
        if let n = name?.trimmingCharacters(in: .whitespacesAndNewlines), !n.isEmpty {
            return n
        }
        return tag_name
    }
}

enum ReleaseChecker {
    static let repo = "exyvt/a-amu-ios"
    private static let seenTagKey = "lastSeenReleaseTag"

    static var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    static func fetchLatest() async -> GitHubRelease? {
        guard let url = URL(string: "https://api.github.com/repos/\(repo)/releases/latest") else { return nil }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            return try JSONDecoder().decode(GitHubRelease.self, from: data)
        } catch {
            return nil
        }
    }

    /// Check for a new GitHub release and notify the user about it.
    @discardableResult
    static func checkOnLaunch() async -> GitHubRelease? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: "notifyReleases") as? Bool ?? true else { return nil }
        guard let rel = await fetchLatest() else { return nil }

        store(rel)
        let seen = defaults.string(forKey: seenTagKey)
        if seen == rel.tag_name { return rel }
        defaults.set(rel.tag_name, forKey: seenTagKey)

        // First check: do not notify about a release the installed app already has.
        if seen == nil && compareVersions(rel.tag_name, currentVersion) <= 0 { return rel }

        await sendNotification(for: rel)
        return rel
    }

    static func store(_ rel: GitHubRelease) {
        let defaults = UserDefaults.standard
        defaults.set(rel.title, forKey: "latestReleaseName")
        defaults.set(rel.tag_name, forKey: "latestReleaseTag")
        defaults.set(rel.html_url, forKey: "latestReleaseURL")
    }

    private static func sendNotification(for rel: GitHubRelease) async {
        let content = UNMutableNotificationContent()
        content.title = "New a-amusement release"
        content.body = "\(rel.title) (\(rel.tag_name)) is out on GitHub. Tap to see it."
        if UserDefaults.standard.object(forKey: "notificationSound") as? Bool ?? true {
            content.sound = .default
        }
        content.userInfo = ["url": rel.html_url]
        let req = UNNotificationRequest(identifier: "release-\(rel.tag_name)", content: content, trigger: nil)
        try? await UNUserNotificationCenter.current().add(req)
    }

    static func compareVersions(_ a: String, _ b: String) -> Int {
        let pa = parts(a)
        let pb = parts(b)
        let count = max(pa.count, pb.count)
        for i in 0..<count {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x < y ? -1 : 1 }
        }
        return 0
    }

    private static func parts(_ v: String) -> [Int] {
        let trimmed = v.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
        return trimmed.split(separator: ".").map { part in
            Int(part.prefix(while: { $0.isNumber })) ?? 0
        }
    }
}
