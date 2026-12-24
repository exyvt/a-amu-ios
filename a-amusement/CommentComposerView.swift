//
//  CommentComposerView.swift
//  a-amusement
//

import SwiftUI

struct CommentComposerView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("commentAnimations") private var commentAnimations = true
    @AppStorage("animationSpeed") private var animationSpeed: Double = 1.0
    let post: APIPost
    @State private var text: String = ""
    @State private var sending = false
    @State private var sent = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                VStack(spacing: 16) {
                    // original post on top
                    ScrollView {
                        PostRowView(post: post)
                            .padding()
                            .glassEffect(.clear, in: .rect(cornerRadius: 16))
                            .padding(.horizontal)
                    }
                    .frame(maxHeight: .infinity)

                    // bottom composer
                    VStack(alignment: .leading, spacing: 8) {
                        if let u = auth.user {
                            HStack(spacing: 8) {
                                AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.3)) }
                                    .frame(width: 32, height: 32).clipShape(Circle())
                                Text("@\(u.username)").font(.subheadline.weight(.semibold))
                            }
                        }
                        TextEditor(text: $text)
                            .frame(minHeight: 100)
                            .padding(8)
                            .glassEffect(.clear, in: .rect(cornerRadius: 14))
                            .disabled(sent)
                        if let error { Text(error).foregroundStyle(.red).font(.footnote) }
                        Button("Send comment") {
                            Task { await send() }
                        }
                        .buttonStyle(.glassProminent)
                        .tint(theme.color)
                        .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || sending || sent)
                    }
                    .padding()
                }
            }
            .navigationTitle("Comment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(sent)
                }
            }
        }
        .tint(theme.color)
        .overlay {
            if sent {
                ZStack {
                    Color.black.opacity(0.2).ignoresSafeArea()
                    VStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(theme.color)
                        Text("Comment sent!")
                            .font(.headline)
                    }
                    .padding(28)
                    .glassEffect(.clear, in: .rect(cornerRadius: 24, style: .continuous))
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
        }
    }

    private func send() async {
        guard let t = auth.token, !sending, !sent else { return }
        sending = true
        defer { sending = false }
        do {
            _ = try await APIClient.addComment(token: t, postId: post.id, content: text)
            NotificationCenter.default.post(name: .newPostCreated, object: nil)
            if animationsEnabled && commentAnimations {
                withAnimation(.spring(response: 0.35 * animationSpeed, dampingFraction: 0.6)) {
                    sent = true
                }
                try? await Task.sleep(nanoseconds: UInt64(750_000_000 * animationSpeed))
            }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
