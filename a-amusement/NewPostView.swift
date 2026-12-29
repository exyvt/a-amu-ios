//
//  NewPostView.swift
//  a-amusement
//

import SwiftUI
import PhotosUI
import UIKit

struct NewPostView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("postAnimations") private var postAnimations = true
    @AppStorage("animationSpeed") private var animationSpeed: Double = 1.0
    @AppStorage("listenBrainzToken") private var listenBrainzToken: String = ""
    @AppStorage("postSignature") private var postSignature: String = ""

    @State private var text: String = ""
    @State private var pickedItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var imagePreview: Image?
    @State private var posting = false
    @State private var posted = false
    @State private var error: String?
    @State private var attachingSong = false
    @State private var attachError: String?
    @State private var includeSpotify = true
    @State private var showSongPicker = false
    @State private var recentSongs: [ListenBrainzTrack] = []
    @State private var schedulePost = false
    @State private var scheduleDate = Date().addingTimeInterval(3600)
    @State private var currentDraftId: UUID? = nil
    @State private var showDrafts = false
    @State private var pendingDraft: PostDraft? = nil
    @State private var showDraftSaved = false

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        // Composer card
                        VStack(alignment: .leading, spacing: 14) {
                            if let u = auth.user {
                                HStack(spacing: 12) {
                                    AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.3)) }
                                        .frame(width: 40, height: 40).clipShape(Circle())
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(u.display_name).font(.subheadline.weight(.semibold))
                                        Text("@\(u.username)").font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text("\(text.count)")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(.gray.opacity(0.15)))
                                }
                            }

                            ZStack(alignment: .topLeading) {
                                TextEditor(text: $text)
                                    .frame(minHeight: 180)
                                    .padding(10)
                                    .glassEffect(.clear, in: .rect(cornerRadius: 14))
                                    .disabled(posted)
                                if text.isEmpty {
                                    Text("What's on your mind?")
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 16)
                                        .padding(.top, 18)
                                        .allowsHitTesting(false)
                                }
                            }

                            if let img = imagePreview {
                                ZStack(alignment: .topTrailing) {
                                    img.resizable().scaledToFit()
                                        .frame(maxHeight: 280)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white.opacity(0.15), lineWidth: 1))
                                    Button {
                                        imageData = nil
                                        imagePreview = nil
                                        pickedItem = nil
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.title2)
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, .black.opacity(0.6))
                                            .shadow(radius: 4)
                                    }
                                    .padding(8)
                                }
                            }
                        }
                        .padding(16)
                        .glassEffect(.clear, in: .rect(cornerRadius: 20))
                        .padding(.horizontal)

                        // Attachment actions
                        HStack(spacing: 12) {
                            PhotosPicker(selection: $pickedItem, matching: .images) {
                                Label("Photo", systemImage: "photo")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)

                            if !listenBrainzToken.isEmpty {
                                Button {
                                    Task { await attachCurrentSong() }
                                } label: {
                                    Label(attachingSong ? "…" : "Song", systemImage: "music.note")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.glass)
                                .disabled(attachingSong)
                            }

                            Button {
                                showDrafts = true
                            } label: {
                                Label("Drafts", systemImage: "doc.text")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)
                        }
                        .padding(.horizontal)

                        // Options card
                        VStack(alignment: .leading, spacing: 12) {
                            if !listenBrainzToken.isEmpty {
                                Toggle("Include Spotify link", isOn: $includeSpotify)
                            }
                            if let attachError {
                                Text(attachError).foregroundStyle(.red).font(.footnote)
                            }
                            Toggle("Schedule post", isOn: $schedulePost)
                            if schedulePost {
                                DatePicker("Post at", selection: $scheduleDate, in: Date()...)
                                    .datePickerStyle(.graphical)
                            }
                            if let error { Text(error).foregroundStyle(.red).font(.footnote) }
                        }
                        .padding(16)
                        .glassEffect(.clear, in: .rect(cornerRadius: 20))
                        .padding(.horizontal)

                        // Post button
                        Button {
                            Task { await post() }
                        } label: {
                            if posting {
                                ProgressView().tint(.white)
                            } else {
                                Text("Post").font(.headline)
                            }
                        }
                        .buttonStyle(.glassProminent)
                        .tint(theme.color)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal)
                        .disabled((text.trimmingCharacters(in: .whitespaces).isEmpty && imageData == nil) || posting || posted)
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle("New post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        saveDraftIfNeeded()
                        dismiss()
                    }
                        .disabled(posted)
                }
                ToolbarItem(placement: .principal) {
                    Button("Save draft") { saveDraft() }
                        .disabled((text.trimmingCharacters(in: .whitespaces).isEmpty && imageData == nil) || posted)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(posting ? "Posting…" : "Post") { Task { await post() } }
                        .disabled((text.trimmingCharacters(in: .whitespaces).isEmpty && imageData == nil) || posting || posted)
                        .bold()
                        .keyboardShortcut(.return, modifiers: .command)
                }
            }
        }
        .task(id: text + "|" + String(imageData?.count ?? 0)) {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if Task.isCancelled { return }
            await MainActor.run { autoSaveDraftSilently() }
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
            if showDraftSaved {
                ZStack {
                    Color.black.opacity(0.2).ignoresSafeArea()
                    Text("Draft saved")
                        .font(.headline)
                        .padding(16)
                        .glassEffect(.clear, in: .rect(cornerRadius: 16, style: .continuous))
                }
                .transition(.opacity)
            }
        }
        .onChange(of: pickedItem) { _, newItem in
            Task { await loadImage(from: newItem) }
        }
        .sheet(isPresented: $showSongPicker) {
            NavigationStack {
                List {
                    ForEach(recentSongs, id: \.trackName) { track in
                        Button {
                            appendSong(track)
                            showSongPicker = false
                        } label: {
                            VStack(alignment: .leading) {
                                Text(track.trackName).font(.headline)
                                Text(track.artistName).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .navigationTitle("Pick a song")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { showSongPicker = false }
                    }
                }
            }
        }
        .sheet(isPresented: $showDrafts) {
            DraftsView()
                .environmentObject(auth)
        }
        .onChange(of: pendingDraft) { _, d in
            guard let d else { return }
            loadDraft(d)
            pendingDraft = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .draftSelected)) { note in
            if let d = note.object as? PostDraft { loadDraft(d) }
        }
    }

    private func loadDraft(_ d: PostDraft) {
        text = d.text
        imageData = d.imageData
        if let data = d.imageData, let ui = UIImage(data: data) { imagePreview = Image(uiImage: ui) }
        includeSpotify = d.includeSpotify
        schedulePost = d.schedulePost
        if let date = d.scheduleDate { scheduleDate = date }
        currentDraftId = d.id
    }

    private func saveDraft() {
        let draft = PostDraft(id: currentDraftId ?? UUID(), text: text, imageData: imageData, includeSpotify: includeSpotify, schedulePost: schedulePost, scheduleDate: schedulePost ? scheduleDate : nil, createdAt: Date())
        if currentDraftId == nil {
            DraftStore.add(draft)
            currentDraftId = draft.id
        } else {
            DraftStore.update(draft)
        }
        withAnimation { showDraftSaved = true }
        Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            await MainActor.run { withAnimation { showDraftSaved = false } }
        }
    }

    private func saveDraftIfNeeded() {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || imageData != nil {
            saveDraft()
        }
    }

    private func autoSaveDraftSilently() {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || imageData != nil else { return }
        let draft = PostDraft(id: currentDraftId ?? UUID(), text: text, imageData: imageData, includeSpotify: includeSpotify, schedulePost: schedulePost, scheduleDate: schedulePost ? scheduleDate : nil, createdAt: Date())
        if currentDraftId == nil {
            DraftStore.add(draft)
            currentDraftId = draft.id
        } else {
            DraftStore.update(draft)
        }
    }

    private func loadImage(from item: PhotosPickerItem?) async {
        guard let item else { return }
        error = nil
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                error = "Could not read the selected image."
                return
            }
            if data.count > 5 * 1024 * 1024 {
                error = "Image is too large. Maximum size is 5 MB."
                imageData = nil
                imagePreview = nil
                return
            }
            let converted: Data?
            if isHEIC(data) {
                if let ui = UIImage(data: data), let jpeg = ui.jpegData(compressionQuality: 0.9) {
                    converted = jpeg
                } else {
                    error = "Could not convert HEIC image to JPEG."
                    imageData = nil
                    imagePreview = nil
                    return
                }
            } else if isAllowedImage(data) {
                converted = data
            } else {
                error = "Unsupported image type. Use JPEG, PNG, GIF, or WebP."
                imageData = nil
                imagePreview = nil
                return
            }
            guard let finalData = converted else { return }
            if finalData.count > 5 * 1024 * 1024 {
                error = "Image is too large. Maximum size is 5 MB."
                imageData = nil
                imagePreview = nil
                return
            }
            imageData = finalData
            if let ui = UIImage(data: finalData) { imagePreview = Image(uiImage: ui) }
        } catch {
            self.error = "Could not load image: \(error.localizedDescription)"
        }
    }

    private func isHEIC(_ data: Data) -> Bool {
        guard data.count > 12 else { return false }
        let brand = String(data: data[4..<8], encoding: .ascii) ?? ""
        if brand != "ftyp" { return false }
        let type = String(data: data[8..<12], encoding: .ascii) ?? ""
        return ["heic", "heix", "mif1", "hevc", "hevx"].contains(type.lowercased())
    }

    private func isAllowedImage(_ data: Data) -> Bool {
        if data.count < 12 { return false }
        if data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF { return true }
        if data[0] == 0x89 && data[1] == 0x50 && data[2] == 0x4E && data[3] == 0x47 { return true }
        if data[0] == 0x47 && data[1] == 0x49 && data[2] == 0x46 && data[3] == 0x38 { return true }
        let riff = String(data: data[0..<4], encoding: .ascii) ?? ""
        let webp = String(data: data[8..<12], encoding: .ascii) ?? ""
        if riff == "RIFF" && webp == "WEBP" { return true }
        return false
    }

    private func appendSong(_ track: ListenBrainzTrack) {
        var addition = "\n\n🎵 \(track.trackName) — \(track.artistName)"
        if includeSpotify, let url = ListenBrainz.spotifySearchURL(for: track) {
            addition += "\n\(url.absoluteString)"
        }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            text = addition.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            text += addition
        }
        attachError = nil
    }

    private func attachCurrentSong() async {
        attachingSong = true
        defer { attachingSong = false }
        do {
            if let track = try await ListenBrainz.currentlyPlaying(token: listenBrainzToken) {
                appendSong(track)
            } else {
                recentSongs = try await ListenBrainz.recentSongs(token: listenBrainzToken, count: 10)
                if recentSongs.isEmpty {
                    attachError = "No songs found."
                } else {
                    showSongPicker = true
                }
            }
        } catch {
            attachError = error.localizedDescription
        }
    }

    private func post() async {
        guard let t = auth.token else {
            error = "Log in to create posts."
            return
        }
        guard !posting, !posted else { return }
        if schedulePost && scheduleDate > Date() {
            let delay = scheduleDate.timeIntervalSinceNow
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
        posting = true
        defer { posting = false }
        do {
            var content = text
            if !postSignature.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                content += "\n\n\(postSignature)"
            }
            let filename: String
            if let d = imageData {
                if d.count >= 3 && d[0] == 0xFF { filename = "photo.jpg" }
                else if d.count >= 4 && d[0] == 0x89 { filename = "photo.png" }
                else if d.count >= 4 && d[0] == 0x47 { filename = "photo.gif" }
                else { filename = "photo.webp" }
            } else {
                filename = "photo.jpg"
            }
            _ = try await APIClient.createPost(token: t, content: content, image: imageData, filename: filename)
            if let id = currentDraftId { DraftStore.remove(id: id) }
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

extension Notification.Name {
    static let draftSelected = Notification.Name("draftSelected")
}