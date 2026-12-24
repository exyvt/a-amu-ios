//
//  NewPostView.swift
//  a-amusement
//

import SwiftUI
import PhotosUI
import UIKit

struct NewPostView: View {
    @EnvironmentObject var auth: AuthStore
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("postAnimations") private var postAnimations = true
    @AppStorage("animationSpeed") private var animationSpeed: Double = 1.0
    @Environment(\.dismiss) var dismiss
    @State private var text: String = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var imagePreview: Image?
    @State private var posting = false
    @State private var posted = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextEditor(text: $text)
                    .frame(minHeight: 120)
                    .padding(8)
                    .glassEffect(.clear, in: .rect(cornerRadius: 14))
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("What's on your mind?").foregroundStyle(.secondary).padding(16).allowsHitTesting(false)
                        }
                    }

                if let img = imagePreview {
                    img.resizable().scaledToFit().frame(maxHeight: 240).clipShape(RoundedRectangle(cornerRadius: 12))
                }

                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Label("Add photo", systemImage: "photo")
                }
                .buttonStyle(.glass)

                if let error { Text(error).foregroundStyle(.red).font(.footnote) }

                Spacer()
            }
            .padding()
            .navigationTitle("New post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(posted)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") { Task { await post() } }
                        .disabled((text.trimmingCharacters(in: .whitespaces).isEmpty && imageData == nil) || posting || posted)
                        .bold()
                }
            }
        }
        .tint(theme.color)
        .overlay {
            if posted {
                ZStack {
                    Color.black.opacity(0.2).ignoresSafeArea()
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(theme.color)
                        Text("Posted!")
                            .font(.headline)
                    }
                    .padding(28)
                    .glassEffect(.clear, in: .rect(cornerRadius: 24, style: .continuous))
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
            }
        }
        .onChange(of: pickedItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                    imageData = data
                    if let ui = UIImage(data: data) { imagePreview = Image(uiImage: ui) }
                }
            }
        }
    }

    private func post() async {
        guard let t = auth.token else {
            error = "Log in to create posts."
            return
        }
        guard !posting, !posted else { return }
        posting = true
        defer { posting = false }
        do {
            _ = try await APIClient.createPost(token: t, content: text, image: imageData, filename: "photo.jpg")
            NotificationCenter.default.post(name: .newPostCreated, object: nil)
            if animationsEnabled && postAnimations {
                withAnimation(.spring(response: 0.35 * animationSpeed, dampingFraction: 0.6)) {
                    posted = true
                }
                try? await Task.sleep(nanoseconds: UInt64(750_000_000 * animationSpeed))
            }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
