//
//  FeedView.swift
//  a-amusement
//

import Combine
import SwiftUI
import UIKit

struct FeedView: View {
    @EnvironmentObject var auth: AuthStore
    @State private var posts: [APIPost] = []
    @State private var cursor: String?
    @State private var loading = false
    @State private var hasMore = true
    @State private var error: String?
    @State private var loadGeneration = 0
    @State private var hasLoaded = false
    @State private var openedProfile: String?
    @State private var openedTag: String?
    @State private var openedPost: APIPost?
    @State private var commentPost: APIPost?
    @State private var showNotifications = false
    @State private var showSearch = false
    @State private var unread = 0
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("hapticsEnabled") private var haptics = true
    @AppStorage("postCornerRadius") private var cardRadius: Double = 16
    @AppStorage("feedPageSize") private var pageSize: Int = 20
    @State private var feedMode: String = "global"
    @State private var followingUsers: [String] = []
    @State private var userCursors: [String: String] = [:]
    @State private var exhaustedUsers: Set<String> = []
    @AppStorage("titleFont") private var titleFont: FontChoice = .system
    @AppStorage("titleFontScale") private var titleFontScale: Double = 1.0

    var body: some View {
        ZStack {
            AccentGradientBackground()
            Group {
                if posts.isEmpty && (loading || !hasLoaded) {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error, posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text(error)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button {
                            Task { await reload() }
                        } label: {
                            Text("Try again").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .frame(maxWidth: 220)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if posts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No posts yet.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        if auth.isLoggedIn {
                            Picker("Feed", selection: $feedMode) {
                                Text("Global").tag("global")
                                Text("Following").tag("following")
                            }
                            .pickerStyle(.segmented)
                            .padding(.vertical, 6)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .onChange(of: feedMode) { _, _ in
                                posts = []
                                loading = true
                                hasLoaded = false
                                Task { await reload() }
                            }
                        }
                        ForEach(posts) { post in
                            PostRowView(post: post, onOpenProfile: { openedProfile = $0 }, onOpenTag: { openedTag = $0 }, onRepost: { p in Task { await toggleRepost(p) } }, onLike: { p in Task { await like(p) } }, onComment: { openComment($0) }, onOpen: { openedPost = post })
                                .padding()
                                .glassEffect(.clear, in: .rect(cornerRadius: cardRadius, style: .continuous))
                                .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    Task { await like(post) }
                                } label: {
                                    Label("Like", systemImage: post.liked ? "heart.fill" : "heart")
                                }
                                .tint(.red)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button {
                                    openComment(post)
                                } label: {
                                    Label("Comment", systemImage: "bubble.right")
                                }
                                .tint(theme.color)
                                Button {
                                    Task { await toggleRepost(post) }
                                } label: {
                                    Label(post.isReposted ? "Undo repost" : "Repost", systemImage: "arrow.2.squarepath")
                                }
                                .tint(.green)
                            }
                        }
                        if hasMore {
                            HStack { Spacer(); ProgressView(); Spacer() }
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .onAppear { Task { await loadMore() } }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .readableWidth(860)
                }
            }
        }
        .navigationTitle(auth.user.map { "@\($0.username)" } ?? "Feed")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(auth.user.map { "@\($0.username)" } ?? "Feed")
                    .font(titleFont.font(size: 17 * titleFontScale, weight: .semibold))
                    .lineLimit(1)
            }
            ToolbarItem(placement: .topBarLeading) {
                if auth.isLoggedIn {
                    Button { showNotifications = true } label: {
                        Image(systemName: unread > 0 ? "bell.badge.fill" : "bell")
                    }
                    .accessibilityLabel("Notifications")
                    .tint(theme.color)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSearch = true } label: {
                    Image(systemName: "magnifyingglass")
                }
                .accessibilityLabel("Search and trends")
                .tint(theme.color)
            }
        }
        .refreshable { await reload() }
        .task {
            await reload()
            await loadUnread()
        }
        .onReceive(NotificationCenter.default.publisher(for: .newPostCreated)) { _ in
            Task { await reload() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .notificationsChanged)) { _ in
            Task { await loadUnread() }
        }
        .navigationDestination(item: $openedProfile) { username in
            ProfileView(username: username)
        }
        .navigationDestination(item: $openedPost) { post in
            PostDetailView(post: post)
        }
        .navigationDestination(item: $openedTag) { tag in
            SearchView(initialQuery: tag)
        }
        .navigationDestination(isPresented: $showSearch) {
            SearchView()
        }
        .sheet(isPresented: $showNotifications, onDismiss: { Task { await loadUnread() } }) {
            NotificationsView()
                .environmentObject(auth)
        }
        .fullScreenCover(item: $commentPost) { post in
            CommentComposerView(post: post)
                .environmentObject(auth)
        }
    }

    private func openComment(_ post: APIPost) {
        guard auth.isLoggedIn else {
            auth.promptLogin("Log in to comment on posts.")
            return
        }
        commentPost = post
    }

    private func reload() async {
        loadGeneration += 1
        let generation = loadGeneration
        loading = true
        error = nil
        cursor = nil
        hasMore = true
        followingUsers = []
        userCursors = [:]
        exhaustedUsers = []
        defer {
            if generation == loadGeneration {
                loading = false
                if !Task.isCancelled { hasLoaded = true }
            }
        }
        if feedMode == "following" {
            guard let username = auth.user?.username else {
                if generation == loadGeneration {
                    posts = []
                    hasMore = false
                }
                return
            }
            do {
                let users = try await APIClient.following(username: username, limit: 100)
                guard generation == loadGeneration, !Task.isCancelled else { return }
                followingUsers = users.map { $0.username }
            } catch {
                guard generation == loadGeneration, !isTaskCancellation(error) else { return }
                self.error = error.localizedDescription
                hasMore = false
                return
            }
            if followingUsers.isEmpty {
                if generation == loadGeneration {
                    posts = []
                    hasMore = false
                }
                return
            }
        }
        await fetchMore(generation: generation, replacing: true)
    }

    private func loadMore() async {
        guard !loading, hasMore, hasLoaded else { return }
        let generation = loadGeneration
        loading = true
        defer {
            if generation == loadGeneration { loading = false }
        }
        await fetchMore(generation: generation, replacing: false)
    }

    private func fetchMore(generation: Int, replacing: Bool) async {
        do {
            if feedMode == "following" {
                var collected: [APIPost] = []
                for user in followingUsers {
                    if Task.isCancelled || generation != loadGeneration { return }
                    if exhaustedUsers.contains(user) { continue }
                    let c = userCursors[user]
                    let r = try await APIClient.feed(limit: pageSize, cursor: c, username: user, token: auth.token)
                    guard generation == loadGeneration, !Task.isCancelled else { return }
                    collected.append(contentsOf: r.posts)
                    if let next = r.next {
                        userCursors[user] = next
                    } else {
                        exhaustedUsers.insert(user)
                    }
                }
                guard generation == loadGeneration else { return }
                let base = replacing ? [] : posts
                var merged = mergePosts(base: base, incoming: collected)
                merged.sort { $0.created_at > $1.created_at }
                posts = merged
                hasMore = followingUsers.contains { !exhaustedUsers.contains($0) }
            } else {
                let r = try await APIClient.feed(limit: pageSize, cursor: cursor, token: auth.token)
                guard generation == loadGeneration, !Task.isCancelled else { return }
                let base = replacing ? [] : posts
                posts = mergePosts(base: base, incoming: r.posts)
                cursor = r.next
                hasMore = r.next != nil
            }
        } catch {
            guard generation == loadGeneration, !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
            hasMore = false
        }
    }

    private func loadUnread() async {
        guard auth.isLoggedIn, let t = auth.token else {
            unread = 0
            return
        }
        if let r = try? await APIClient.notifications(token: t, limit: 1) {
            unread = r.unread
        }
    }

    private func like(_ post: APIPost) async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to like posts.")
            return
        }
        // Optimistic update for instant feedback.
        if let idx = posts.firstIndex(where: { $0.id == post.id }) {
            let p = posts[idx]
            let newLiked = !p.liked
            let newLikes = max(0, p.likes + (newLiked ? 1 : -1))
            posts[idx] = APIPost(id: p.id, content: p.content, image_url: p.image_url, created_at: p.created_at, url: p.url, author: p.author, likes: newLikes, comments: p.comments, liked: newLiked, reposts: p.reposts, reposted: p.reposted, reposted_by: p.reposted_by)
        }
        do {
            let r = post.liked
                ? try await APIClient.unlike(token: t, postId: post.id)
                : try await APIClient.like(token: t, postId: post.id)
            updatePost(post.id, likes: r.likes, liked: r.liked)
            if haptics {
                Haptics.impact(.light)
            }
        } catch {
            // Revert on failure.
            updatePost(post.id, likes: post.likes, liked: post.liked)
        }
    }

    private func updatePost(_ id: Int, likes: Int, liked: Bool) {
        if let idx = posts.firstIndex(where: { $0.id == id }) {
            let p = posts[idx]
            posts[idx] = APIPost(id: p.id, content: p.content, image_url: p.image_url, created_at: p.created_at, url: p.url, author: p.author, likes: likes, comments: p.comments, liked: liked, reposts: p.reposts, reposted: p.reposted, reposted_by: p.reposted_by)
        }
    }

    private func toggleRepost(_ post: APIPost) async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to repost posts.")
            return
        }
        // Optimistic update for instant feedback.
        if let idx = posts.firstIndex(where: { $0.id == post.id }) {
            let p = posts[idx]
            let newReposted = !p.isReposted
            let newReposts = max(0, p.repostCount + (newReposted ? 1 : -1))
            posts[idx].reposted = newReposted
            posts[idx].reposts = newReposts
        }
        do {
            let r = post.isReposted
                ? try await APIClient.unrepost(token: t, postId: post.id)
                : try await APIClient.repost(token: t, postId: post.id)
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].reposts = r.reposts ?? posts[idx].reposts
                posts[idx].reposted = r.reposted ?? posts[idx].reposted
            }
            if haptics {
                Haptics.impact(.light)
            }
        } catch {
            // Revert on failure.
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].reposts = post.reposts
                posts[idx].reposted = post.reposted
            }
        }
    }
}
