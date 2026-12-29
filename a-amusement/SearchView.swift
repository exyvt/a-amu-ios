//
//  SearchView.swift
//  a-amusement
//

import SwiftUI

struct SearchView: View {
    var initialQuery: String? = nil
    @EnvironmentObject var auth: AuthStore
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("postCornerRadius") private var cardRadius: Double = 16
    @State private var query: String = ""
    @AppStorage("defaultSearchType") private var type: String = "all"
    @AppStorage("searchLimit") private var searchLimit: Int = 20
    @AppStorage("trendsLimit") private var trendsLimit: Int = 20
    @AppStorage("showTrendsInSearch") private var showTrendsInSearch = true
    @AppStorage("searchAutoFocus") private var autoFocus = true
    @State private var users: [APIUser] = []
    @State private var posts: [APIPost] = []
    @State private var trends: [Trend] = []
    @State private var loading = false
    @State private var loadingTrends = false
    @State private var error: String?
    @State private var searchGeneration = 0
    @State private var openedProfile: String?
    @State private var openedPost: APIPost?
    @State private var openedTag: String?
    @State private var commentPost: APIPost?
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            AccentGradientBackground()
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Search posts, users, #tags", text: $query)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($searchFocused)
                            .submitLabel(.search)
                            .onSubmit { Task { await search() } }
                        if !query.isEmpty {
                            Button {
                                query = ""
                                searchGeneration += 1
                                loading = false
                                users = []
                                posts = []
                                error = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear search")
                        }
                    }
                    .padding(10)
                    .glassEffect(.clear, in: .rect(cornerRadius: 14))
                    Picker("Type", selection: $type) {
                        Text("All").tag("all")
                        Text("Users").tag("users")
                        Text("Posts").tag("posts")
                    }
                    .pickerStyle(.menu)
                    .tint(theme.color)
                }
                .padding(.horizontal)
                .padding(.top, 4)

                if loading && users.isEmpty && posts.isEmpty {
                    ProgressView().tint(theme.color).padding()
                } else if let error, users.isEmpty, posts.isEmpty {
                    VStack(spacing: 10) {
                        Text(error).foregroundStyle(.red).font(.footnote)
                        Button("Try again") { Task { await search() } }
                            .buttonStyle(.glass)
                            .tint(theme.color)
                    }
                    .padding()
                } else if trimmedQuery.isEmpty {
                    if showTrendsInSearch {
                        trendsList
                    } else {
                        Spacer()
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            if users.isEmpty && posts.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.largeTitle)
                                        .foregroundStyle(.secondary)
                                    Text("No results for \"\(trimmedQuery)\".")
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.top, 40)
                            }
                            if !users.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Users").font(.headline).padding(.horizontal)
                                    ForEach(users) { u in
                                        NavigationLink {
                                            ProfileView(username: u.username)
                                        } label: {
                                            HStack(spacing: 10) {
                                                AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.25)) }
                                                    .frame(width: 40, height: 40).clipShape(Circle())
                                                VStack(alignment: .leading) {
                                                    HStack(spacing: 4) {
                                                        Text(u.display_name).font(.subheadline.weight(.semibold))
                                                        if let badge = u.verifiedBadge {
                                                            Image(systemName: "checkmark.seal.fill").font(.caption2).foregroundStyle(badge == "staff" ? .purple : .blue)
                                                        }
                                                    }
                                                    Text("@\(u.username)").font(.caption).foregroundStyle(.secondary)
                                                }
                                                Spacer()
                                            }
                                            .padding()
                                            .glassEffect(.clear, in: .rect(cornerRadius: 14))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            if !posts.isEmpty {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Posts").font(.headline).padding(.horizontal)
                                    ForEach(posts) { p in
                                        PostRowView(post: p, onOpenProfile: { openedProfile = $0 }, onOpenTag: { openedTag = $0 }, onRepost: { item in Task { await toggleRepost(item) } }, onLike: { item in Task { await like(item) } }, onComment: { openComment($0) }, onOpen: { openedPost = p })
                                            .padding()
                                            .glassEffect(.clear, in: .rect(cornerRadius: cardRadius, style: .continuous))
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                    .refreshable { await search() }
                }
                Spacer(minLength: 0)
            }
        }
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $openedProfile) { username in
            ProfileView(username: username)
        }
        .navigationDestination(item: $openedPost) { post in
            PostDetailView(post: post)
        }
        .navigationDestination(item: $openedTag) { tag in
            SearchView(initialQuery: tag)
        }
        .fullScreenCover(item: $commentPost, onDismiss: { if !trimmedQuery.isEmpty { Task { await search() } } }) { post in
            CommentComposerView(post: post)
                .environmentObject(auth)
        }
        .task {
            if let q = initialQuery, !q.isEmpty, query.isEmpty {
                query = q
                await search()
            } else {
                await loadTrends()
                if autoFocus {
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    searchFocused = true
                }
            }
        }
    }

    @ViewBuilder private var trendsList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Trends", systemImage: "flame.fill")
                        .font(.headline)
                        .foregroundStyle(theme.color)
                    Spacer()
                    if loadingTrends {
                        ProgressView()
                    }
                }
                .padding(.horizontal)
                if trends.isEmpty && !loadingTrends {
                    Text("No trends right now.")
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.top, 8)
                }
                ForEach(trends) { t in
                    Button {
                        query = t.query
                        searchFocused = false
                        Task { await search() }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "number")
                                .font(.headline)
                                .foregroundStyle(theme.color)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(theme.color.opacity(0.15)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.label).font(.headline).foregroundStyle(.primary)
                                Text("\(t.posts) posts · \(t.likes) likes")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glassEffect(.clear, in: .rect(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(BouncyButtonStyle())
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .refreshable { await loadTrends() }
    }

    private func loadTrends() async {
        loadingTrends = true
        defer { loadingTrends = false }
        if let t = try? await APIClient.trends(limit: trendsLimit) {
            trends = t
        }
    }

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

    private func search() async {
        let q = trimmedQuery
        guard !q.isEmpty else { return }
        searchGeneration += 1
        let generation = searchGeneration
        loading = true
        error = nil
        defer {
            if generation == searchGeneration { loading = false }
        }
        do {
            let r = try await APIClient.search(q: q, type: type, limit: searchLimit)
            guard generation == searchGeneration, !Task.isCancelled else { return }
            users = r.users ?? []
            posts = mergePosts(base: [], incoming: r.posts ?? [])
        } catch {
            guard generation == searchGeneration, !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
        }
    }
}
