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
                    if posts.isEmpty && !loading {
                        Text("No posts yet.").foregroundStyle(.secondary).padding(.vertical, 24)
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(posts) { p in
                            PostRowView(post: p, onOpenProfile: { openedProfile = $0 }, onOpenTag: { openedTag = $0 }, onRepost: { item in Task { await toggleRepost(item) } }, onLike: { item in Task { await like(item) } }, onComment: { openComment($0) }, onOpen: { openedPost = p })
                                .padding()
                                .glassEffect(.clear, in: .rect(cornerRadius: cardRadius, style: .continuous))
                        }
                        if hasMore {
                            ProgressView().onAppear { Task { await loadMore() } }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("@\(username)")
        .navigationBarTitleDisplayMode(.inline)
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
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [theme.color.opacity(0.4), theme.color.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)
                AsyncImage(url: u.avatarURL) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Image(systemName: "person.fill")
                        .font(.system(size: 46))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 108, height: 108)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.7), theme.color.opacity(0.55)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                        .frame(width: 108, height: 108)
                )
            }
            .shadow(color: theme.color.opacity(0.28), radius: 16, y: 7)

            VStack(spacing: 2) {
                Text(u.display_name)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                Text("@\(u.username)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
                }
                .padding(.top, 2)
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
        do {
            user = try await APIClient.user(username: username)
            await reload()
        } catch { self.error = error.localizedDescription }
    }

    private func reload() async {
        cursor = nil; hasMore = true; posts = []
        await loadMore()
    }

    private func loadMore() async {
        guard !loading, hasMore else { return }
        loading = true; defer { loading = false }
        do {
            let r = try await APIClient.userPosts(username: username, limit: pageSize, cursor: cursor)
            posts.append(contentsOf: r.posts)
            cursor = r.next
            hasMore = r.next != nil
        } catch { hasMore = false }
    }
}
