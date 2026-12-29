//
//  PostRowView.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct PostRowView: View {
    let post: APIPost
    var onOpenProfile: ((String) -> Void)? = nil
    var onOpenTag: ((String) -> Void)? = nil
    var onRepost: ((APIPost) -> Void)? = nil
    var onLike: ((APIPost) -> Void)? = nil
    var onComment: ((APIPost) -> Void)? = nil
    var onOpen: (() -> Void)? = nil
    @State private var showImage = false
    @State private var lastInteraction = Date.distantPast
    @State private var sharePayload: SharePayload?
    @State private var showShareDialog = false
    @State private var makingSnapshot = false
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("showPostImages") private var showPostImages = true
    @AppStorage("showLinkPreviews") private var showLinkPreviews = true
    @AppStorage("showRepostButton") private var showRepostButton = true
    @AppStorage("showRepostedBy") private var showRepostedBy = true
    @AppStorage("showAvatarsInFeed") private var showAvatars = true
    @AppStorage("hideLikeCounts") private var hideLikeCounts = false
    @AppStorage("postFontScale") private var fontScale: Double = 1.0
    @AppStorage("compactCards") private var compactCards = false
    @AppStorage("imageCornerRadius") private var imageRadius: Double = 12
    @AppStorage("showTimestamps") private var showTimestamps = true
    @AppStorage("showCommentCount") private var showCommentCount = true
    @AppStorage("showDisplayNameInPosts") private var showDisplayName = true
    @AppStorage("postFont") private var postFont: FontChoice = .system
    @AppStorage("usernameFont") private var usernameFont: FontChoice = .system
    @AppStorage("usernameFontScale") private var usernameScale: Double = 1.0
    @AppStorage("postLineSpacing") private var lineSpacing: Double = 2
    @AppStorage("imageMaxHeight") private var imageMaxHeight: Double = 260
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("likeAnimations") private var likeAnimations = true
    @AppStorage("repostAnimations") private var repostAnimations = true
    @AppStorage("showShareOnCards") private var showShareOnCards = true
    @State private var likeBurst = 0
    @State private var repostBurst = 0

    private var hasEmbeddableLink: Bool {
        guard let u = RichText.firstURL(in: post.content) else { return false }
        let host = u.host?.lowercased() ?? ""
        return host.contains("youtube.com") || host == "youtu.be" || host == "open.spotify.com" || host.contains("soundcloud.com")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compactCards ? 6 : 8) {
            if showRepostedBy, let rb = post.reposted_by {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.2.squarepath")
                    Text("Reposted by @\(rb.username)")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                if showAvatars {
                    Button {
                        lastInteraction = Date()
                        onOpenProfile?(post.author.username)
                    } label: {
                        AsyncImage(url: post.author.avatarURL) { img in
                            img.resizable().scaledToFill()
                        } placeholder: {
                            Circle().fill(.gray.opacity(0.25))
                                .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
                        }
                        .frame(width: 36, height: 36)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 1) {
                    if showDisplayName {
                        HStack(spacing: 4) {
                            Text(post.author.display_name)
                                .font(usernameFont.font(size: 15 * usernameScale, weight: .semibold))
                            if let badge = post.author.verifiedBadge {
                                Image(systemName: "checkmark.seal.fill")
                                    .font(.caption)
                                    .foregroundStyle(badge == "staff" ? .purple : .blue)
                                    .accessibilityLabel(badge == "staff" ? "Staff" : "Verified")
                            }
                        }
                    }
                    Text("@\(post.author.username)")
                        .font(usernameFont.font(size: 12 * usernameScale))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if showTimestamps {
                    Text(post.created_at.formattedDateOrRelative)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            if !post.content.isEmpty {
                Text(RichText.attributed(post.content, hidingLinks: hasEmbeddableLink))
                    .font(postFont.font(size: 17 * fontScale))
                    .lineSpacing(lineSpacing)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if showPostImages, let url = post.imageURL {
                Button {
                    lastInteraction = Date()
                    showImage = true
                } label: {
                    AsyncImage(url: url) { img in
                        img.resizable().scaledToFit()
                    } placeholder: { Rectangle().fill(.gray.opacity(0.2)) }
                    .frame(maxHeight: imageMaxHeight)
                    .clipShape(RoundedRectangle(cornerRadius: imageRadius, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            if showLinkPreviews, let linkURL = RichText.firstURL(in: post.content) {
                LinkPreviewView(url: linkURL)
            }
            HStack(spacing: 18) {
                likeButton
                commentButton
                if showRepostButton {
                    if let onRepost {
                        Button {
                            lastInteraction = Date()
                            onRepost(post)
                        } label: {
                            repostLabel
                        }
                        .buttonStyle(BouncyButtonStyle())
                    } else {
                        repostLabel
                    }
                }
                Spacer(minLength: 0)
                if showShareOnCards {
                    Button {
                        lastInteraction = Date()
                        showShareDialog = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(BouncyButtonStyle())
                    .accessibilityLabel("Share post")
                }
            }
            .font(.caption)
        }
        .padding(.vertical, compactCards ? 2 : 6)
        .contentShape(Rectangle())
        .simultaneousGesture(
            TapGesture().onEnded {
                guard let onOpen else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                    if Date().timeIntervalSince(lastInteraction) > 0.35 {
                        onOpen()
                    }
                }
            }
        )
        .environment(\.openURL, OpenURLAction { url in
            let handled = RichText.handle(url, openUser: { name in
                lastInteraction = Date()
                onOpenProfile?(name)
            }, openTag: { name in
                lastInteraction = Date()
                onOpenTag?(name)
            })
            return handled ? .handled : .systemAction
        })
        .onChange(of: post.liked) { _, liked in
            if liked { likeBurst += 1 }
        }
        .onChange(of: post.isReposted) { _, reposted in
            if reposted { repostBurst += 1 }
        }
        .overlay {
            ZStack {
                BurstOverlay(icon: "heart.fill", color: .red, trigger: likeBurst, enabled: animationsEnabled && likeAnimations)
                BurstOverlay(icon: "arrow.2.squarepath", color: theme.color, trigger: repostBurst, enabled: animationsEnabled && repostAnimations)
                if makingSnapshot {
                    ProgressView()
                        .padding(14)
                        .glassEffect(.clear, in: .circle)
                }
            }
        }
        .sheet(isPresented: $showImage) {
            if let url = post.imageURL {
                ImageViewer(url: url)
            }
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
    }

    @ViewBuilder private var likeButton: some View {
        let label = Group {
            if hideLikeCounts {
                Image(systemName: post.liked ? "heart.fill" : "heart")
                    .foregroundStyle(post.liked ? .red : .secondary)
                    .bounce(animationsEnabled && likeAnimations, value: post.liked)
            } else {
                Label("\(post.likes)", systemImage: post.liked ? "heart.fill" : "heart")
                    .foregroundStyle(post.liked ? .red : .secondary)
                    .bounce(animationsEnabled && likeAnimations, value: post.liked)
            }
        }
        if let onLike {
            Button {
                lastInteraction = Date()
                onLike(post)
            } label: {
                label
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel(post.liked ? "Unlike" : "Like")
        } else {
            label
        }
    }

    @ViewBuilder private var commentButton: some View {
        let label = Group {
            if showCommentCount {
                Label("\(post.comments)", systemImage: "bubble.right")
                    .foregroundStyle(.secondary)
            } else {
                Image(systemName: "bubble.right")
                    .foregroundStyle(.secondary)
            }
        }
        if let onComment {
            Button {
                lastInteraction = Date()
                onComment(post)
            } label: {
                label
            }
            .buttonStyle(BouncyButtonStyle())
            .accessibilityLabel("Comment")
        } else {
            label
        }
    }

    private var repostLabel: some View {
        Label("\(post.repostCount)", systemImage: "arrow.2.squarepath")
            .foregroundStyle(post.isReposted ? theme.color : .secondary)
            .bounce(animationsEnabled && repostAnimations, value: post.isReposted)
    }
}

struct ImageViewer: View {
    let url: URL
    @Environment(\.dismiss) var dismiss
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var sharePayload: SharePayload?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                AsyncImage(url: url) { img in
                    img.resizable().scaledToFit()
                } placeholder: { ProgressView().tint(.white) }
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnifyGesture()
                        .onChanged { value in
                            scale = min(max(lastScale * value.magnification, 1), 6)
                        }
                        .onEnded { _ in
                            lastScale = scale
                            if scale <= 1 {
                                withAnimation(.spring()) { resetZoom() }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture()
                        .onChanged { value in
                            guard scale > 1 else { return }
                            offset = CGSize(
                                width: lastOffset.width + value.translation.width,
                                height: lastOffset.height + value.translation.height
                            )
                        }
                        .onEnded { _ in lastOffset = offset }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring()) {
                        if scale > 1 {
                            resetZoom()
                        } else {
                            scale = 2.5
                            lastScale = 2.5
                        }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        sharePayload = SharePayload(items: [url])
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .sheet(item: $sharePayload) { payload in
                ActivityView(items: payload.items)
            }
        }
    }

    private func resetZoom() {
        scale = 1
        lastScale = 1
        offset = .zero
        lastOffset = .zero
    }
}
