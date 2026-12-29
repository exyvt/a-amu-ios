//
//  ProfileView.swift
//  a-amusement
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var auth: AuthStore
    let username: String
    @State private var user: APIUser?
    @State private var posts: [APIPost] = []
    @State private var cursor: String?
    @State private var hasMore = true
    @State private var loading = false
    @State private var error: String?
    @State private var loadGeneration = 0
    @State private var hasLoaded = false
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("postCornerRadius") private var cardRadius: Double = 16
    @AppStorage("showJoinDate") private var showJoinDate = true
    @AppStorage("showBio") private var showBio = true
    @AppStorage("showProfileStats") private var showProfileStats = true
    @AppStorage("feedPageSize") private var pageSize = 20
    @State private var openedProfile: String?
    @State private var openedPost: APIPost?
    @State private var openedTag: String?
    @State private var commentPost: APIPost?
    @State private var showAvatarViewer = false
    @State private var showShareProfile = false
    @State private var profileShareURL: URL?
    @State private var isFollowing: Bool = false
    @State private var showFollowers = false
    @State private var showFollowing = false
    @State private var followersList: [APIUser] = []
    @State private var followingList: [APIUser] = []

    var body: some View {
        ZStack {
            AccentGradientBackground()
            ScrollView {
                VStack(spacing: 16) {
                    if let u = user {
                        profileHeader(u)
                    }
                    if let error {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                    if posts.isEmpty && (loading || !hasLoaded) {
                        ProgressView().padding(.vertical, 24)
                    } else if posts.isEmpty && error == nil && hasLoaded {
                        Text("No posts yet.").foregroundStyle(.secondary).padding(.vertical, 24)
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(posts) { p in
                            PostRowView(post: p, onOpenProfile: { openedProfile = $0 }, onOpenTag: { openedTag = $0 }, onRepost: { item in Task { await toggleRepost(item) } }, onLike: { item in Task { await like(item) } }, onComment: { openComment($0) }, onOpen: { openedPost = p })
                                .padding()
                                .glassEffect(.clear, in: .rect(cornerRadius: cardRadius, style: .continuous))
                        }
                        if hasMore && hasLoaded {
                            ProgressView().onAppear { Task { await loadMore() } }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .readableWidth(860)
            }
        }
        .navigationTitle("@\(username)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if let url = URL(string: "https://app.a-amu.uk/users/\(username)") {
                        profileShareURL = url
                        showShareProfile = true
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share profile")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    if let url = URL(string: "https://app.a-amu.uk/users/\(username)") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Image(systemName: "safari")
                }
                .accessibilityLabel("Open in browser")
            }
        }
        .sheet(isPresented: $showShareProfile) {
            if let url = profileShareURL {
                ActivityView(items: [url])
            }
        }
        .sheet(isPresented: $showFollowers) {
            FollowListView(title: "Followers", loader: { try await APIClient.followers(username: username) })
        }
        .sheet(isPresented: $showFollowing) {
            FollowListView(title: "Following", loader: { try await APIClient.following(username: username) })
        }
        .fullScreenCover(isPresented: $showAvatarViewer) {
            if let url = user?.avatarURL {
                ImageViewer(url: url)
            }
        }
        .task { await load() }
        .refreshable { await reload() }
        .navigationDestination(item: $openedProfile) { username in
            ProfileView(username: username)
        }
        .navigationDestination(item: $openedPost) { post in
            PostDetailView(post: post)
        }
        .navigationDestination(item: $openedTag) { tag in
            SearchView(initialQuery: tag)
        }
        .fullScreenCover(item: $commentPost, onDismiss: { Task { await reload() } }) { post in
            CommentComposerView(post: post)
                .environmentObject(auth)
        }
        .environment(\.openURL, OpenURLAction { url in
            let handled = RichText.handle(url, openUser: { openedProfile = $0 }, openTag: { openedTag = $0 })
            return handled ? .handled : .systemAction
        })
        .tint(theme.color)
    }

    // MARK: - Header card

    private func profileHeader(_ u: APIUser) -> some View {
        VStack(spacing: 12) {
            Button {
                if u.avatarURL != nil { showAvatarViewer = true }
            } label: {
                AsyncImage(url: u.avatarURL) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Image(systemName: "person.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 140, height: 140)
                .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .shadow(color: theme.color.opacity(0.28), radius: 16, y: 7)

            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text(u.display_name)
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                    if let badge = u.verifiedBadge {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(badge == "staff" ? .purple : .blue)
                            .font(.title3)
                            .accessibilityLabel(badge == "staff" ? "Staff" : "Verified")
                    }
                }
                Text("@\(u.username)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if (u.role ?? "").lowercased().contains("admin") {
                    Text("Admin")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.blue))
                }
            }

            if showBio, let bio = u.bio, !bio.isEmpty {
                Text(RichText.attributed(bio))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 4)
            }

            if showJoinDate, let joined = u.created_at, !joined.isEmpty {
                Label("Joined \(joined.formattedDay)", systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if showProfileStats {
                Divider().opacity(0.4)
                HStack(spacing: 0) {
                    statBlock(value: "\(u.posts ?? posts.count)", label: "Posts", icon: "square.text.square")
                    if let f = u.followers {
                        Button { showFollowers = true } label: {
                            statBlock(value: "\(f)", label: "Followers", icon: "person.2")
                        }
                        .buttonStyle(.plain)
                    }
                    if let f = u.following {
                        Button { showFollowing = true } label: {
                            statBlock(value: "\(f)", label: "Following", icon: "person.2.fill")
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 2)
            }

            if auth.isLoggedIn, username != auth.user?.username {
                Button {
                    Task { await toggleFollow() }
                } label: {
                    Text(isFollowing ? "Unfollow" : "Follow")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .glassEffect(.clear, in: .capsule)
                }
                .buttonStyle(.plain)
                .tint(theme.color)
                .padding(.top, 6)
            }
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 18)
        .frame(maxWidth: .infinity)
        .glassEffect(.clear, in: .rect(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [theme.color.opacity(0.5), Color.white.opacity(0.12), theme.color.opacity(0.25)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.3
                )
        )
        .shadow(color: .black.opacity(0.07), radius: 14, y: 6)
    }

    private func statBlock(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(theme.color)
                Text(value)
                    .font(.headline)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Actions

    private func openComment(_ post: APIPost) {
        guard auth.isLoggedIn else {
            auth.promptLogin("Log in to comment on posts.")
            return
        }
        commentPost = post
    }

    private func like(_ post: APIPost) async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to like posts.")
            return
        }
        do {
            let r = post.liked
                ? try await APIClient.unlike(token: t, postId: post.id)
                : try await APIClient.like(token: t, postId: post.id)
            updatePost(post.id, likes: r.likes, liked: r.liked)
        } catch { }
    }

    private func updatePost(_ id: Int, likes: Int, liked: Bool) {
        if let idx = posts.firstIndex(where: { $0.id == id }) {
            let p = posts[idx]
            posts[idx] = APIPost(id: p.id, content: p.content, image_url: p.image_url, created_at: p.created_at, url: p.url, author: p.author, likes: likes, comments: p.comments, liked: liked, reposts: p.reposts, reposted: p.reposted, reposted_by: p.reposted_by)
        }
    }

    private func toggleFollow() async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to follow people.")
            return
        }
        do {
            let r = isFollowing
                ? try await APIClient.unfollow(token: t, username: username)
                : try await APIClient.follow(token: t, username: username)
            isFollowing = r.following
            if var u = user {
                u = APIUser(username: u.username, display_name: u.display_name, bio: u.bio, avatar_url: u.avatar_url, banner_url: u.banner_url, role: u.role, verified: u.verified, verified_badge: u.verifiedBadge, created_at: u.created_at, profile_url: u.profile_url, email: u.email, posts: u.posts, followers: r.followers, following: u.following, is_following: r.following)
                user = u
            }
        } catch { }
    }

    private func toggleRepost(_ post: APIPost) async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to repost posts.")
            return
        }
        do {
            let r = post.isReposted
                ? try await APIClient.unrepost(token: t, postId: post.id)
                : try await APIClient.repost(token: t, postId: post.id)
            if let idx = posts.firstIndex(where: { $0.id == post.id }) {
                posts[idx].reposts = r.reposts
                posts[idx].reposted = r.reposted
            }
        } catch { }
    }

    private func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        loading = true
        error = nil
        cursor = nil
        hasMore = true
        defer {
            if generation == loadGeneration {
                loading = false
                if !Task.isCancelled { hasLoaded = true }
            }
        }
        do {
            let u = try await APIClient.user(username: username, token: auth.token)
            guard generation == loadGeneration, !Task.isCancelled else { return }
            user = u
            isFollowing = u.isFollowing
        } catch {
            guard generation == loadGeneration, !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
            return
        }
        await fetchPosts(generation: generation, replacing: true)
    }

    private func reload() async {
        loadGeneration += 1
        let generation = loadGeneration
        loading = true
        error = nil
        cursor = nil
        hasMore = true
        defer {
            if generation == loadGeneration {
                loading = false
                if !Task.isCancelled { hasLoaded = true }
            }
        }
        await fetchPosts(generation: generation, replacing: true)
    }

    private func loadMore() async {
        guard !loading, hasMore, hasLoaded else { return }
        let generation = loadGeneration
        loading = true
        defer {
            if generation == loadGeneration { loading = false }
        }
        await fetchPosts(generation: generation, replacing: false)
    }

    private func fetchPosts(generation: Int, replacing: Bool) async {
        do {
            let r = try await APIClient.userPosts(username: username, limit: pageSize, cursor: replacing ? nil : cursor)
            guard generation == loadGeneration, !Task.isCancelled else { return }
            let base = replacing ? [] : posts
            posts = mergePosts(base: base, incoming: r.posts)
            cursor = r.next
            hasMore = r.next != nil
        } catch {
            guard generation == loadGeneration, !isTaskCancellation(error) else { return }
            hasMore = false
            if posts.isEmpty { self.error = error.localizedDescription }
        }
    }
}

struct FollowListView: View {
    let title: String
    let loader: () async throws -> [APIUser]
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var users: [APIUser] = []
    @State private var loading = true
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    ProgressView()
                } else if users.isEmpty {
                    Text("No users.").foregroundStyle(.secondary)
                } else {
                    List(users) { u in
                        HStack {
                            AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.25)) }
                                .frame(width: 36, height: 36).clipShape(Circle())
                            VStack(alignment: .leading) {
                                HStack(spacing: 4) {
                                    Text(u.display_name).font(.subheadline.weight(.semibold))
                                    if let badge = u.verifiedBadge {
                                        Image(systemName: "checkmark.seal.fill").font(.caption2).foregroundStyle(badge == "staff" ? .purple : .blue)
                                    }
                                }
                                Text("@\(u.username)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
            .task {
                do { users = try await loader() } catch { }
                loading = false
            }
        }
    }
}
