//
//  AAmusementWidgets.swift
//  a-amusement-widget
//

import SwiftUI
import UIKit
import WidgetKit

// MARK: - API models

private struct WidgetAuthor: Decodable {
    let username: String
    let display_name: String
    let avatar_url: String?
}

private struct WidgetPost: Decodable {
    let id: Int
    let content: String
    let image_url: String?
    let created_at: String
    let author: WidgetAuthor
    let likes: Int
    let comments: Int
}

private struct WidgetPostsResponse: Decodable {
    let ok: Bool
    let posts: [WidgetPost]?
}

private struct WidgetTrend: Decodable, Identifiable {
    let label: String
    let query: String
    let posts: Int
    let likes: Int
    var id: String { label }
}

private struct WidgetTrendsResponse: Decodable {
    let ok: Bool
    let trends: [WidgetTrend]?
}

private enum WidgetAPI {
    static func latestPost() async -> WidgetPost? {
        guard let url = URL(string: "https://app.a-amu.uk/api/v1/posts?limit=1") else { return nil }
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return (try? JSONDecoder().decode(WidgetPostsResponse.self, from: data))?.posts?.first
    }

    static func downloadImage(from urlString: String?) async -> Data? {
        guard let raw = urlString, !raw.isEmpty else { return nil }
        let resolved = raw.lowercased().hasPrefix("http") ? raw : "https://app.a-amu.uk\(raw.hasPrefix("/") ? raw : "/\(raw)")"
        guard let url = URL(string: resolved) else { return nil }
        guard let (data, resp) = try? await URLSession.shared.data(from: url) else { return nil }
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
        return data
    }

    static func trends() async -> [WidgetTrend] {
        guard let url = URL(string: "https://app.a-amu.uk/api/v1/trends?limit=3") else { return [] }
        guard let (data, _) = try? await URLSession.shared.data(from: url) else { return [] }
        return (try? JSONDecoder().decode(WidgetTrendsResponse.self, from: data))?.trends ?? []
    }
}

private extension String {
    var widgetDate: String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: self) else { return String(prefix(10)) }
        let out = DateFormatter()
        out.dateStyle = .medium
        out.timeStyle = .none
        return out.string(from: date)
    }
}

// MARK: - Latest post widget

private struct LatestPostEntry: TimelineEntry {
    let date: Date
    let post: WidgetPost?
    let imageData: Data?
}

private struct LatestPostProvider: TimelineProvider {
    func placeholder(in context: Context) -> LatestPostEntry {
        LatestPostEntry(
            date: Date(),
            post: WidgetPost(
                id: 0,
                content: "The latest post from a-amusement shows here.",
                image_url: nil,
                created_at: "",
                author: WidgetAuthor(username: "a-amusement", display_name: "a-amusement", avatar_url: nil),
                likes: 0,
                comments: 0
            ),
            imageData: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (LatestPostEntry) -> Void) {
        Task {
            let post = await WidgetAPI.latestPost()
            let imageData = await WidgetAPI.downloadImage(from: post?.image_url)
            completion(LatestPostEntry(date: Date(), post: post, imageData: imageData))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LatestPostEntry>) -> Void) {
        Task {
            let post = await WidgetAPI.latestPost()
            let imageData = await WidgetAPI.downloadImage(from: post?.image_url)
            let entry = LatestPostEntry(date: Date(), post: post, imageData: imageData)
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date().addingTimeInterval(900)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

private struct LatestPostWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LatestPostEntry

    var body: some View {
        Group {
            if let post = entry.post {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(.blue)
                        Text("@\(post.author.username)")
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if family == .systemMedium, !post.created_at.isEmpty {
                            Text(post.created_at.widgetDate)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Text(post.content.isEmpty ? "New post" : post.content)
                        .font(family == .systemSmall ? .subheadline : .body)
                        .lineLimit(family == .systemSmall ? 4 : 3)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if family != .systemSmall {
                        if let data = entry.imageData, let ui = UIImage(data: data) {
                            Image(uiImage: ui)
                                .resizable()
                                .widgetAccentedRenderingMode(.fullColor)
                                .scaledToFill()
                                .frame(height: 80)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else if post.image_url != nil {
                            Rectangle().fill(.gray.opacity(0.2))
                                .frame(height: 80)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    Spacer(minLength: 0)

                    HStack(spacing: 10) {
                        Label("\(post.likes)", systemImage: "heart")
                            .foregroundStyle(.red)
                        Label("\(post.comments)", systemImage: "bubble.right")
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                        Text("a-amu")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.blue)
                    }
                    .font(.caption2)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No post right now")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color.blue.opacity(0.24), Color(.systemBackground), Color.blue.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .widgetURL(entry.post.flatMap { URL(string: "https://app.a-amu.uk/posts/\($0.id)") } ?? URL(string: "https://app.a-amu.uk"))
    }
}

struct LatestPostWidget: Widget {
    let kind = "LatestPostWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LatestPostProvider()) { entry in
            LatestPostWidgetView(entry: entry)
        }
        .configurationDisplayName("Latest post")
        .description("Shows the latest post from a-amusement.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Trends widget

private struct TrendsEntry: TimelineEntry {
    let date: Date
    let trends: [WidgetTrend]
}

private struct TrendsProvider: TimelineProvider {
    func placeholder(in context: Context) -> TrendsEntry {
        TrendsEntry(date: Date(), trends: [
            WidgetTrend(label: "#a-amusement", query: "a-amusement", posts: 12, likes: 48),
            WidgetTrend(label: "#hello", query: "hello", posts: 5, likes: 10)
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (TrendsEntry) -> Void) {
        Task {
            let trends = await WidgetAPI.trends()
            completion(TrendsEntry(date: Date(), trends: trends))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TrendsEntry>) -> Void) {
        Task {
            let trends = await WidgetAPI.trends()
            let entry = TrendsEntry(date: Date(), trends: trends)
            let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

private struct TrendsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TrendsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Text("Trends")
                    .font(.headline)
                Spacer(minLength: 0)
                Text("a-amu")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.blue)
            }
            if entry.trends.isEmpty {
                Spacer()
                Text("No trends right now.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ForEach(entry.trends.prefix(3)) { trend in
                    HStack(spacing: 8) {
                        Text("#")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(trend.label)
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                            Text("\(trend.posts) posts · \(trend.likes) likes")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [Color.purple.opacity(0.22), Color(.systemBackground), Color.blue.opacity(0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .widgetURL(URL(string: "https://app.a-amu.uk"))
    }
}

struct TrendsWidget: Widget {
    let kind = "TrendsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TrendsProvider()) { entry in
            TrendsWidgetView(entry: entry)
        }
        .configurationDisplayName("Trends")
        .description("Shows trending topics on a-amusement.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct AAmusementWidgetBundle: WidgetBundle {
    var body: some Widget {
        LatestPostWidget()
        TrendsWidget()
    }
}
