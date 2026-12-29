//
//  SharePost.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct SharePayload: Identifiable {
    let id = UUID()
    let items: [Any]
}

/// Native share sheet (Messages, WhatsApp, AirDrop, and so on).
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Renders a post card as a screenshot for sharing.
enum PostSnapshot {
    @MainActor
    static func makeImage(for post: APIPost) async -> UIImage? {
        let avatar = await loadImage(post.author.avatarURL)
        let image = await loadImage(post.imageURL)
        let themeRaw = UserDefaults.standard.string(forKey: "theme") ?? "blue"
        let accent = AppTheme(rawValue: themeRaw)?.color ?? .blue

        let content = PostSnapshotView(post: post, avatar: avatar, image: image, accent: accent)
            .frame(width: 380)
            .padding(20)
            .background(
                LinearGradient(
                    colors: [accent.opacity(0.28), Color.white, accent.opacity(0.14)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        return renderer.uiImage
    }

    private static func loadImage(_ url: URL?) async -> UIImage? {
        guard let url else { return nil }
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return UIImage(data: data)
    }
}

struct PostSnapshotView: View {
    let post: APIPost
    let avatar: UIImage?
    let image: UIImage?
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Group {
                    if let avatar {
                        Image(uiImage: avatar).resizable().scaledToFill()
                    } else {
                        Circle()
                            .fill(accent.opacity(0.25))
                            .overlay(
                                Text(String(post.author.username.prefix(1)).uppercased())
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(accent)
                            )
                    }
                }
                .frame(width: 44, height: 44)
                .clipShape(Circle())

                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(post.author.display_name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.88))
                        if post.author.isVerified || post.author.isAdmin {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(post.author.isAdmin ? Color.blue : accent)
                        }
                    }
                    Text("@\(post.author.username)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
                Spacer(minLength: 0)
                Text("a-amu")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent.opacity(0.7))
            }

            if !post.content.isEmpty {
                Text(post.content)
                    .font(.system(size: 17))
                    .lineSpacing(2)
                    .foregroundStyle(Color.black.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 16) {
                Label("\(post.likes)", systemImage: "heart.fill")
                    .foregroundStyle(.red)
                Label("\(post.comments)", systemImage: "bubble.right")
                    .foregroundStyle(Color.black.opacity(0.55))
                if post.repostCount > 0 {
                    Label("\(post.repostCount)", systemImage: "arrow.2.squarepath")
                        .foregroundStyle(Color.black.opacity(0.55))
                }
                Spacer(minLength: 0)
                if !post.created_at.isEmpty {
                    Text(post.created_at.formattedDay)
                        .foregroundStyle(Color.black.opacity(0.45))
                }
            }
            .font(.system(size: 12))
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.88))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(accent.opacity(0.35), lineWidth: 1)
        )
    }
}
