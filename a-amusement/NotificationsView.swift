//
//  NotificationsView.swift
//  a-amusement
//

import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("notificationsPageSize") private var pageSize = 20
    @AppStorage("notificationMode") private var notificationMode: String = "everyone"
    @State private var items: [APINotification] = []
    @State private var unread = 0
    @State private var loading = false
    @State private var clearing = false
    @State private var error: String?
    @State private var openedPost: APIPost?
    @State private var openedProfile: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                Group {
                    if loading && items.isEmpty {
                        ProgressView().tint(theme.color)
                    } else if let error, items.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text(error)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Try again") { Task { await load() } }
                                .buttonStyle(.glass)
                                .tint(theme.color)
                        }
                        .padding()
                    } else if items.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "bell.slash")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("No notifications yet.")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 10) {
                                ForEach(items) { n in
                                    Button { Task { await open(n) } } label: {
                                        notificationRow(n)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding()
                        }
                        .refreshable { await load() }
                    }
                }
            }
            .navigationTitle(unread > 0 ? "Notifications (\(unread))" : "Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Clear", role: .destructive) {
                        Task { await clearAll() }
                    }
                    .disabled(items.isEmpty || clearing)
                }
            }
            .task { await load() }
            .navigationDestination(item: $openedPost) { p in
                PostDetailView(post: p)
            }
            .navigationDestination(item: $openedProfile) { username in
                ProfileView(username: username)
            }
        }
        .tint(theme.color)
    }

    private func notificationRow(_ n: APINotification) -> some View {
        HStack(alignment: .top, spacing: 12) {
            AsyncImage(url: n.actor?.avatarURL) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Circle().fill(.gray.opacity(0.25))
                    .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text("@\(n.actor?.username ?? "someone")")
                        .font(.subheadline.weight(.semibold))
                    if let a = n.actor, let badge = a.verifiedBadge {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption2)
                            .foregroundStyle(badge == "staff" ? .purple : .blue)
                    }
                    Text(actionText(n.kind))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    if !n.read {
                        Circle().fill(theme.color).frame(width: 8, height: 8)
                    }
                }
                if let content = n.post?.content, !content.isEmpty {
                    Text(content)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Text(n.created_at.formattedDate)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.clear, in: .rect(cornerRadius: 16, style: .continuous))
        .opacity(n.read ? 0.75 : 1)
    }

    private func actionText(_ kind: String) -> String {
        switch kind {
        case "new_post": return "just posted!"
        case "like": return "liked your post"
        case "comment": return "commented on your post"
        case "follow": return "started following you"
        case "mention": return "mentioned you"
        case "reply": return "replied to you"
        case "repost": return "reposted your post"
        default: return kind.replacingOccurrences(of: "_", with: " ")
        }
    }

    private func load() async {
        guard let t = auth.token else { return }
        loading = true
        error = nil
        defer { loading = false }
        do {
            let r = try await APIClient.notifications(token: t, limit: pageSize)
            items = r.items.filter { Self.modeAllows($0.kind, mode: notificationMode) }
            unread = r.unread
        } catch {
            guard !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
        }
    }

    private func clearAll() async {
        guard let t = auth.token else { return }
        clearing = true
        defer { clearing = false }
        do {
            _ = try await APIClient.markRead(token: t)
            items = []
            unread = 0
            NotificationCenter.default.post(name: .notificationsChanged, object: nil)
        } catch {
            guard !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
        }
    }

    private static func modeAllows(_ kind: String, mode: String) -> Bool {
        switch mode {
        case "all_off": return false
        case "follows": return kind == "new_post"
        case "interactions": return kind != "new_post"
        default: return true
        }
    }

    private func open(_ n: APINotification) async {
        if let t = auth.token, !n.read {
            if let u = try? await APIClient.markRead(token: t, upTo: n.id) {
                if let idx = items.firstIndex(where: { $0.id == n.id }) {
                    let old = items[idx]
                    items[idx] = APINotification(
                        id: old.id,
                        kind: old.kind,
                        post_id: old.post_id,
                        created_at: old.created_at,
                        read: true,
                        actor: old.actor,
                        post: old.post
                    )
                }
                unread = u
                NotificationCenter.default.post(name: .notificationsChanged, object: nil)
            }
        }
        if let pid = n.post_id {
            if let p = try? await APIClient.post(id: pid) {
                openedPost = p
            }
        } else if let actor = n.actor {
            openedProfile = actor.username
        }
    }
}
