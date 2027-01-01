//
//  PostDetailView.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct PostDetailView: View {
    @EnvironmentObject var auth: AuthStore
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("hapticsEnabled") private var haptics = true
    @AppStorage("postCornerRadius") private var cardRadius: Double = 16
    @AppStorage("confirmDeletePost") private var confirmDeletePost = true
    @AppStorage("confirmDeleteComment") private var confirmDeleteComment = true
    @AppStorage("showShareButton") private var showShareButton = true
    @AppStorage("commentFont") private var commentFont: FontChoice = .system
    @AppStorage("commentFontScale") private var commentScale: Double = 1.0
    @AppStorage("usernameFont") private var usernameFont: FontChoice = .system
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("likeAnimations") private var likeAnimations = true
    @AppStorage("repostAnimations") private var repostAnimations = true
    @AppStorage("commentAnimations") private var commentAnimations = true
    @AppStorage("animationSpeed") private var animationSpeed: Double = 1.0
    @State private var pendingComment: APIComment?
    @Environment(\.dismiss) var dismiss
    let initial: APIPost
    @State private var post: APIPost
    @State private var comments: [APIComment] = []
    @State private var loading = false
    @State private var showComposer = false
    @State private var showDeleteConfirm = false
    @State private var openedProfile: String?
    @State private var openedTag: String?
    @State private var sharePayload: SharePayload?
    @State private var showShareDialog = false
    @State private var makingSnapshot = false

    init(post: APIPost) {
        self.initial = post
        _post = State(initialValue: post)
    }

    var body: some View {
        ZStack {
            AccentGradientBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    PostRowView(post: post, onOpenProfile: { openedProfile = $0 }, onOpenTag: { openedTag = $0 }, onRepost: { _ in Task { await toggleRepost() } }, onLike: { _ in Task { await toggleLike() } }, onComment: { _ in openComment() })
                        .padding()
                        .glassEffect(.clear, in: .rect(cornerRadius: cardRadius, style: .continuous))
                    Divider()
                    HStack {
                        Text("Comments")
                            .font(.headline)
                        Text("(\(comments.count))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    if loading && comments.isEmpty {
                        ProgressView().tint(theme.color).padding(.vertical)
                    } else if comments.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "bubble.left.and.bubble.right")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                            Text("No comments yet.")
                                .foregroundStyle(.secondary)
                            Text("Be the first to say something.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    ForEach(comments) { c in
                        commentRow(c)
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }
                    if auth.isLoggedIn {
                        Button {
                            showComposer = true
                        } label: {
                            Label("Write a comment", systemImage: "square.and.pencil")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(theme.color)
                    } else {
                        Button {
                            auth.promptLogin("Log in to comment on posts.")
                        } label: {
                            Label("Log in to comment", systemImage: "lock")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .tint(theme.color)
                    }
                }
                .padding()
                .readableWidth(860)
                .refreshable { await load() }
                .animation((animationsEnabled && commentAnimations) ? .spring(response: 0.4 * animationSpeed, dampingFraction: 0.78) : nil, value: comments)
            }
            if makingSnapshot {
                ProgressView()
                    .padding(16)
                    .glassEffect(.clear, in: .circle)
            }
        }
        .navigationTitle("@\(post.author.username)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if auth.user?.username == post.author.username {
                    Button("Delete", role: .destructive) {
                        if confirmDeletePost {
                            showDeleteConfirm = true
                        } else {
                            Task { await deletePost() }
                        }
                    }
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await toggleRepost() }
                } label: {
                    Image(systemName: "arrow.2.squarepath")
                        .foregroundStyle(post.isReposted ? theme.color : .primary)
                        .bounce(animationsEnabled && repostAnimations, value: post.isReposted)
                }
                .accessibilityLabel(post.isReposted ? "Undo repost" : "Repost")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await toggleLike() }
                } label: {
                    Image(systemName: post.liked ? "heart.fill" : "heart")
                        .bounce(animationsEnabled && likeAnimations, value: post.liked)
                }
            }
            if showShareButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showShareDialog = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share post")
                }
            }
        }
        .task { await load() }
        .tint(theme.color)
        .navigationDestination(item: $openedProfile) { username in
            ProfileView(username: username)
        }
        .navigationDestination(item: $openedTag) { tag in
            SearchView(initialQuery: tag)
        }
        .environment(\.openURL, OpenURLAction { url in
            let handled = RichText.handle(url, openUser: { name in openedProfile = name }, openTag: { name in openedTag = name })
            return handled ? .handled : .systemAction
        })
        .fullScreenCover(isPresented: $showComposer, onDismiss: { Task { await load() } }) {
            CommentComposerView(post: post)
                .environmentObject(auth)
        }
        .confirmationDialog("Share post", isPresented: $showShareDialog, titleVisibility: .visible) {
            Button("Copy text") {
                UIPasteboard.general.string = post.content
            }
            Button("Share link") {
                let urlString = post.url ?? "https://app.a-amu.uk/post.php?id=\(post.id)"
                if let u = URL(string: urlString) {
                    sharePayload = SharePayload(items: [u])
                }
            }
            Button("Share screenshot") {
                Task {
                    makingSnapshot = true
                    let image = await PostSnapshot.makeImage(for: post)
                    makingSnapshot = false
                    if let image {
                        sharePayload = SharePayload(items: [image])
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $sharePayload) { payload in
            ActivityView(items: payload.items)
        }
        .confirmationDialog("Delete this post?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { Task { await deletePost() } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete this comment?", isPresented: Binding(get: { pendingComment != nil }, set: { if !$0 { pendingComment = nil } }), titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                let target = pendingComment
                pendingComment = nil
                if let target { Task { await deleteComment(target) } }
            }
            Button("Cancel", role: .cancel) { pendingComment = nil }
        }
    }

    private func openComment() {
        guard auth.isLoggedIn else {
            auth.promptLogin("Log in to comment on posts.")
            return
        }
        showComposer = true
    }

    @ViewBuilder
    private func commentRow(_ c: APIComment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                openedProfile = c.author.username
            } label: {
                AsyncImage(url: c.author.avatarURL) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Circle().fill(.gray.opacity(0.25))
                        .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
                }
                .frame(width: 36, height: 36)
                .clipShape(Circle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(c.author.display_name.isEmpty ? "@\(c.author.username)" : c.author.display_name)
                        .font(usernameFont.font(size: 13, weight: .semibold))
                    if let badge = c.author.verifiedBadge {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption2)
                            .foregroundStyle(badge == "staff" ? .purple : .blue)
                            .accessibilityLabel(badge == "staff" ? "Staff" : "Verified")
                    }
                    Text("@\(c.author.username)")
                        .font(usernameFont.font(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    Text(c.created_at.formattedDateOrRelative)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(RichText.attributed(c.content))
                    .font(commentFont.font(size: 16 * commentScale))
                    .lineSpacing(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if auth.user?.username == c.author.username {
                Button {
                    if confirmDeleteComment {
                        pendingComment = c
                    } else {
                        Task { await deleteComment(c) }
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red.opacity(0.8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.clear, in: .rect(cornerRadius: 16, style: .continuous))
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            post = try await APIClient.post(id: initial.id)
            comments = try await APIClient.comments(postId: initial.id)
        } catch { }
    }

    private func toggleLike() async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to like posts.")
            return
        }
        let wasLiked = post.liked
        let oldLikes = post.likes
        // Optimistic update for instant feedback.
        post = APIPost(id: post.id, content: post.content, image_url: post.image_url, created_at: post.created_at, url: post.url, author: post.author, likes: max(0, post.likes + (wasLiked ? -1 : 1)), comments: post.comments, liked: !wasLiked, reposts: post.reposts, reposted: post.reposted, reposted_by: post.reposted_by)
        do {
            let r = wasLiked
                ? try await APIClient.unlike(token: t, postId: post.id)
                : try await APIClient.like(token: t, postId: post.id)
            post = APIPost(id: post.id, content: post.content, image_url: post.image_url, created_at: post.created_at, url: post.url, author: post.author, likes: r.likes, comments: post.comments, liked: r.liked, reposts: post.reposts, reposted: post.reposted, reposted_by: post.reposted_by)
            if haptics {
                Haptics.impact(.light)
            }
        } catch {
            // Revert on failure.
            post = APIPost(id: post.id, content: post.content, image_url: post.image_url, created_at: post.created_at, url: post.url, author: post.author, likes: oldLikes, comments: post.comments, liked: wasLiked, reposts: post.reposts, reposted: post.reposted, reposted_by: post.reposted_by)
        }
    }

    private func toggleRepost() async {
        guard let t = auth.token else {
            auth.promptLogin("Log in to repost posts.")
            return
        }
        let wasReposted = post.isReposted
        let oldReposts = post.repostCount
        // Optimistic update for instant feedback.
        post.reposted = !wasReposted
        post.reposts = max(0, oldReposts + (wasReposted ? -1 : 1))
        do {
            let r = wasReposted
                ? try await APIClient.unrepost(token: t, postId: post.id)
                : try await APIClient.repost(token: t, postId: post.id)
            post.reposts = r.reposts ?? post.reposts
            post.reposted = r.reposted ?? post.reposted
            if haptics {
                Haptics.impact(.light)
            }
        } catch {
            // Revert on failure.
            post.reposted = wasReposted
            post.reposts = oldReposts
        }
    }

    private func deleteComment(_ c: APIComment) async {
        guard let t = auth.token else { return }
        do {
            try await APIClient.deleteComment(token: t, id: c.id)
            comments.removeAll { $0.id == c.id }
        } catch { }
    }

    private func deletePost() async {
        guard let t = auth.token else { return }
        do {
            try await APIClient.deletePost(token: t, id: post.id)
            dismiss()
        } catch { }
    }
}