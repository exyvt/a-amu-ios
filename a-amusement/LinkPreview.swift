//
//  LinkPreview.swift
//  a-amusement
//

import LinkPresentation
import SwiftUI
import UIKit
import WebKit

struct LinkPreviewView: View {
    let url: URL

    @State private var metadata: LPLinkMetadata?
    @State private var previewImage: UIImage?
    @State private var loading = true
    @State private var failed = false
    @State private var resolvedURL: URL?

    private var effectiveURL: URL { resolvedURL ?? url }
    private var embedURL: URL? { Self.embedURL(for: effectiveURL) }

    var body: some View {
        Group {
            if let eu = embedURL {
                EmbedPlayerView(url: eu)
            } else {
                genericBody
            }
        }
        .task(id: url) {
            let host = url.host?.lowercased() ?? ""
            if host.contains("soundcloud.com") {
                let parts = url.pathComponents.filter { $0 != "/" }
                if host == "on.soundcloud.com" || parts.count < 2 {
                    if let final = await resolveRedirect(for: url) {
                        resolvedURL = final
                    }
                    return
                }
            }
            guard embedURL == nil else { return }
            await load()
        }
    }

    @ViewBuilder
    private var genericBody: some View {
        if failed {
            EmptyView()
        } else if let metadata {
            Button {
                UIApplication.shared.open(metadata.url ?? url)
            } label: {
                HStack(spacing: 10) {
                    if let img = previewImage {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.gray.opacity(0.15))
                            .frame(width: 72, height: 72)
                            .overlay(Image(systemName: "link").foregroundStyle(.secondary))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(metadata.title ?? url.host ?? url.absoluteString)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(2)
                            .foregroundStyle(.primary)
                        Text((metadata.url ?? url).host ?? "")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.quaternary))
            }
            .buttonStyle(.plain)
        } else if loading {
            HStack(spacing: 8) {
                ProgressView()
                Text("Loading preview…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            EmptyView()
        }
    }

    // MARK: - Embed URL detection

    static func embedURL(for url: URL) -> URL? {
        let host = url.host?.lowercased() ?? ""
        // YouTube
        if host.contains("youtube.com") || host == "youtu.be" {
            if let id = youtubeID(from: url) {
                return URL(string: "https://www.youtube.com/embed/\(id)?playsinline=1&rel=0")
            }
        }
        // Spotify
        if host == "open.spotify.com" {
            let parts = url.pathComponents.filter { $0 != "/" }
            if parts.count >= 2, ["track", "album", "playlist", "artist", "episode", "show"].contains(parts[0]) {
                return URL(string: "https://open.spotify.com/embed/\(parts[0])/\(parts[1])")
            }
        }
        // SoundCloud
        if host.contains("soundcloud.com") {
            let parts = url.pathComponents.filter { $0 != "/" }
            if parts.count >= 2 {
                let encoded = url.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? url.absoluteString
                return URL(string: "https://w.soundcloud.com/player/?url=\(encoded)&color=%23ff5500&auto_play=false&hide_related=false&show_comments=true&show_user=true&show_reposts=false&show_teaser=true")
            }
        }
        return nil
    }

    private static func youtubeID(from url: URL) -> String? {
        let host = url.host?.lowercased() ?? ""
        if host == "youtu.be" {
            return url.pathComponents.dropFirst().first
        }
        if host.contains("youtube.com") {
            if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let v = comps.queryItems?.first(where: { $0.name == "v" })?.value {
                return v
            }
            let parts = url.pathComponents
            if parts.count >= 3, parts[1] == "embed" || parts[1] == "shorts" || parts[1] == "v" {
                return parts[2]
            }
        }
        return nil
    }

    // MARK: - Load

    private func resolveRedirect(for url: URL) async -> URL? {
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        do {
            let (_, resp) = try await URLSession.shared.data(for: req)
            return resp.url
        } catch {
            return nil
        }
    }

    private func load() async {
        loading = true
        failed = false
        if let cached = LinkPreviewCache.metadata(for: url) {
            metadata = cached
            previewImage = LinkPreviewCache.image(for: url)
            loading = false
            return
        }
        let provider = LPMetadataProvider()
        do {
            let md: LPLinkMetadata = try await withCheckedThrowingContinuation { cont in
                provider.startFetchingMetadata(for: url) { metadata, error in
                    if let error {
                        cont.resume(throwing: error)
                    } else if let metadata {
                        cont.resume(returning: metadata)
                    } else {
                        cont.resume(throwing: URLError(.badServerResponse))
                    }
                }
            }
            LinkPreviewCache.store(metadata: md, for: url)
            metadata = md
            if let imageProvider = md.imageProvider ?? md.iconProvider {
                if let img = await loadImage(from: imageProvider) {
                    LinkPreviewCache.store(image: img, for: url)
                    previewImage = img
                }
            }
            loading = false
        } catch {
            failed = true
            loading = false
        }
    }

    private func loadImage(from provider: NSItemProvider) async -> UIImage? {
        await withCheckedContinuation { cont in
            provider.loadObject(ofClass: UIImage.self) { obj, _ in
                cont.resume(returning: obj as? UIImage)
            }
        }
    }
}

// MARK: - Embed player

struct EmbedPlayerView: View {
    let url: URL
    private var height: CGFloat {
        if url.absoluteString.contains("spotify.com") { return 152 }
        if url.absoluteString.contains("soundcloud.com") {
            return url.absoluteString.contains("/sets/") ? 450 : 166
        }
        return 200
    }
    var body: some View {
        EmbedWebView(url: url)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.quaternary))
    }
}

struct EmbedWebView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url != url {
            uiView.load(URLRequest(url: url))
        }
    }
}

enum LinkPreviewCache {
    private static var metadataStore: [URL: LPLinkMetadata] = [:]
    private static var imageStore: [URL: UIImage] = [:]
    private static let lock = NSLock()

    static func metadata(for url: URL) -> LPLinkMetadata? {
        lock.lock(); defer { lock.unlock() }
        return metadataStore[url]
    }
    static func image(for url: URL) -> UIImage? {
        lock.lock(); defer { lock.unlock() }
        return imageStore[url]
    }
    static func store(metadata value: LPLinkMetadata, for url: URL) {
        lock.lock(); defer { lock.unlock() }
        metadataStore[url] = value
    }
    static func store(image value: UIImage, for url: URL) {
        lock.lock(); defer { lock.unlock() }
        imageStore[url] = value
    }
}
