//
//  NotificationService.swift
//  a-amusement
//

import Foundation
import UserNotifications
import UIKit

final class ForegroundNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound, .badge]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        if let s = info["url"] as? String, let url = URL(string: s) {
            await MainActor.run { UIApplication.shared.open(url) }
        }
    }
}

enum NotificationService {
    static let delegate = ForegroundNotificationDelegate()

    static func configure() {
        UNUserNotificationCenter.current().delegate = delegate
    }

    static func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
            if granted {
                await MainActor.run { UIApplication.shared.registerForRemoteNotifications() }
            }
            return granted
        } catch {
            return false
        }
    }

    static func poll(token: String, lastId: Int, username: String? = nil) async -> Int {
        var newLast = lastId
        do {
            let r = try await APIClient.notifications(token: token, after: lastId > 0 ? lastId : nil, limit: 20)
            let defaults = UserDefaults.standard
            var notified = defaults.array(forKey: "notifiedNotifIds") as? [Int] ?? []
            var notifiedSet = Set(notified)
            let soundOn = defaults.object(forKey: "notificationSound") as? Bool ?? true
            let previewOn = defaults.object(forKey: "notificationPreview") as? Bool ?? true
            let badgeOn = defaults.object(forKey: "notificationBadge") as? Bool ?? true
            for n in r.items where !n.read {
                if notifiedSet.contains(n.id) { continue }
                if let actor = n.actor?.username, let me = username, actor.lowercased() == me.lowercased() {
                    notified.append(n.id); notifiedSet.insert(n.id); continue
                }
                let kind = kindKey(n.kind)
                if !modeAllows(kind) {
                    notified.append(n.id); notifiedSet.insert(n.id); continue
                }
                if !isEnabled(kind) {
                    notified.append(n.id); notifiedSet.insert(n.id); continue
                }
                let actor = n.actor?.username ?? "someone"
                let content = UNMutableNotificationContent()
                content.title = title(kind, actor: actor)
                content.body = body(kind, post: n.post?.content, preview: previewOn)
                if soundOn { content.sound = .default }
                let req = UNNotificationRequest(identifier: "aa-\(n.id)", content: content, trigger: nil)
                try? await UNUserNotificationCenter.current().add(req)
                notified.append(n.id)
                notifiedSet.insert(n.id)
            }
            defaults.set(notified.count > 500 ? Array(notified.suffix(400)) : notified, forKey: "notifiedNotifIds")
            if r.latestId > 0 { newLast = r.latestId }
            if badgeOn {
                await MainActor.run {
                    UIApplication.shared.applicationIconBadgeNumber = r.unread
                }
            }
        } catch { }
        return newLast
    }

    private static func kindKey(_ raw: String) -> String {
        let k = raw.lowercased()
        if k.contains("new_post") || k == "post" || k.contains("posted") { return "new_post" }
        if k.contains("like") { return "like" }
        if k.contains("repost") { return "repost" }
        if k.contains("comment") || k.contains("reply") { return "comment" }
        if k.contains("mention") { return "mention" }
        if k.contains("follow") { return "follow" }
        return k
    }

    private static func modeAllows(_ kind: String) -> Bool {
        let mode = UserDefaults.standard.string(forKey: "notificationMode") ?? "everyone"
        switch mode {
        case "all_off": return false
        case "follows": return kind == "new_post"
        case "interactions": return kind != "new_post"
        default: return true
        }
    }

    private static func isEnabled(_ kind: String) -> Bool {
        let d = UserDefaults.standard
        func flag(_ key: String) -> Bool { d.object(forKey: key) as? Bool ?? true }
        switch kind {
        case "new_post": return flag("notifyPosts")
        case "like": return flag("notifyLikes")
        case "repost": return flag("notifyReposts")
        case "comment": return flag("notifyComments")
        case "mention": return flag("notifyMentions")
        case "follow": return flag("notifyFollows")
        default: return true
        }
    }

    private static func title(_ kind: String, actor: String) -> String {
        switch kind {
        case "new_post": return "@\(actor) just posted!"
        case "like": return "@\(actor) liked your post"
        case "repost": return "@\(actor) reposted your post"
        case "comment": return "@\(actor) commented on your post"
        case "mention": return "@\(actor) mentioned you"
        case "follow": return "@\(actor) started following you"
        default: return "@\(actor) interacted with you"
        }
    }

    private static func body(_ kind: String, post: String?, preview: Bool) -> String {
        if preview, let p = post?.trimmingCharacters(in: .whitespacesAndNewlines), !p.isEmpty {
            return p.count > 140 ? String(p.prefix(140)) + "…" : p
        }
        switch kind {
        case "new_post": return "Tap to read the post."
        case "like": return "Tap to see who liked it."
        case "repost": return "Your post has a new repost."
        case "comment": return "Someone left a new comment."
        case "mention": return "You were mentioned in a post."
        case "follow": return "Tap to see their profile."
        default: return "Open the app to see it."
        }
    }
}
