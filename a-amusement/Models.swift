//
//  Models.swift
//  a-amusement
//

import Foundation

enum APIError: LocalizedError {
    case badStatus(Int, String?)
    case decoding(String)
    case missingToken
    case network(String)

    var errorDescription: String? {
        switch self {
        case .badStatus(_, let m): return m ?? "Request failed."
        case .decoding(let m): return m
        case .missingToken: return "No token saved. Log in first."
        case .network(let m): return m
        }
    }
}

struct APIUser: Codable, Identifiable, Hashable {
    let username: String
    let display_name: String
    let bio: String?
    let avatar_url: String?
    let banner_url: String?
    let role: String?
    let verified: Bool?
    let verified_badge: String?
    let created_at: String?
    let profile_url: String?
    let email: String?
    let posts: Int?
    let followers: Int?
    let following: Int?
    let is_following: Bool?

    var id: String { username }
    var avatarURL: URL? { URLHelper.resolve(avatar_url) }
    var bannerURL: URL? { URLHelper.resolve(banner_url) }
    var isFollowing: Bool { is_following ?? false }
    var isVerified: Bool { verified == true }
    var isAdmin: Bool { (role ?? "").lowercased().contains("admin") }
    var verifiedBadge: String? {
        if let b = verified_badge, !b.isEmpty { return b }
        if isAdmin { return "staff" }
        if isVerified { return "verified" }
        return nil
    }
}

struct APIPost: Codable, Identifiable, Hashable {
    let id: Int
    let content: String
    let image_url: String?
    let created_at: String
    let url: String?
    let author: APIUser
    let likes: Int
    let comments: Int
    let liked: Bool
    var reposts: Int? = nil
    var reposted: Bool? = nil
    var reposted_by: APIRepostedBy? = nil

    var imageURL: URL? { URLHelper.resolve(image_url) }
    var repostCount: Int { reposts ?? 0 }
    var isReposted: Bool { reposted ?? false }
}

struct APIRepostedBy: Codable, Hashable {
    let username: String
    let display_name: String?
    let avatar_url: String?

    init(username: String, display_name: String? = nil, avatar_url: String? = nil) {
        self.username = username
        self.display_name = display_name
        self.avatar_url = avatar_url
    }

    init(from decoder: Decoder) throws {
        if let s = try? decoder.singleValueContainer().decode(String.self) {
            username = s
            display_name = nil
            avatar_url = nil
            return
        }
        let k = try decoder.container(keyedBy: CodingKeys.self)
        username = try k.decode(String.self, forKey: .username)
        display_name = try k.decodeIfPresent(String.self, forKey: .display_name)
        avatar_url = try k.decodeIfPresent(String.self, forKey: .avatar_url)
    }

    private enum CodingKeys: String, CodingKey { case username, display_name, avatar_url }
}

struct APIComment: Codable, Identifiable, Hashable {
    let id: Int
    let content: String
    let created_at: String
    let author: APIUser
}

struct APINotificationPost: Codable, Hashable {
    let id: Int
    let content: String?
    let image_url: String?
    let created_at: String?
    let url: String?
}

struct APINotificationActor: Codable, Hashable {
    let username: String
    let display_name: String
    let avatar_url: String?
    let profile_url: String?
    let verified: Bool?
    let verified_badge: String?
    let role: String?
    var avatarURL: URL? { URLHelper.resolve(avatar_url) }
    var isVerified: Bool { verified == true }
    var isAdmin: Bool { (role ?? "").lowercased().contains("admin") }
    var verifiedBadge: String? {
        if let b = verified_badge, !b.isEmpty { return b }
        if isAdmin { return "staff" }
        if isVerified { return "verified" }
        return nil
    }
}

struct APINotification: Codable, Identifiable, Hashable {
    let id: Int
    let kind: String
    let post_id: Int?
    let created_at: String
    let read: Bool
    let actor: APINotificationActor?
    let post: APINotificationPost?
}

struct Trend: Codable, Identifiable, Hashable {
    let label: String
    let query: String
    let kind: String
    let posts: Int
    let likes: Int
    let comments: Int
    let url: String?
    let last_used_at: String?
    var id: String { label }
}

enum URLHelper {
    static let site = URL(string: "https://app.a-amu.uk")!
    static func resolve(_ path: String?) -> URL? {
        guard let p = path, !p.isEmpty else { return nil }
        if p.lowercased().hasPrefix("http") { return URL(string: p) }
        return URL(string: p, relativeTo: site)?.absoluteURL
    }
}

// Response wrappers
struct OKFlag: Decodable { let ok: Bool; let error: String?; let code: String? }

struct MeResponse: Decodable { let ok: Bool; let user: APIUser?; let error: String? }
struct UserResponse: Decodable { let ok: Bool; let user: APIUser?; let error: String? }
struct FollowResponse: Decodable { let ok: Bool; let following: Bool?; let followers: Int?; let error: String? }
struct FollowersResponse: Decodable { let ok: Bool; let users: [APIUser]?; let error: String? }
struct PostsResponse: Decodable { let ok: Bool; let posts: [APIPost]?; let next_cursor: String?; let error: String? }
struct PostResponse: Decodable { let ok: Bool; let post: APIPost?; let error: String? }
struct DeleteResponse: Decodable { let ok: Bool; let deleted: Bool?; let id: Int?; let error: String? }
struct CommentsResponse: Decodable { let ok: Bool; let comments: [APIComment]?; let error: String? }
struct CommentResponse: Decodable { let ok: Bool; let comment: APIComment?; let error: String? }
struct LikeResponse: Decodable { let ok: Bool; let liked: Bool?; let likes: Int?; let error: String? }
struct RepostResponse: Decodable { let ok: Bool; let reposted: Bool?; let reposts: Int?; let post: APIPost?; let error: String? }
struct SearchResponse: Decodable {
    let ok: Bool
    let query: String?
    let users: [APIUser]?
    let posts: [APIPost]?
    let next_cursor: String?
    let error: String?
}
struct TrendsResponse: Decodable { let ok: Bool; let trends: [Trend]?; let error: String? }
struct NotificationsResponse: Decodable {
    let ok: Bool
    let unread: Int?
    let latest_id: Int?
    let notifications: [APINotification]?
    let error: String?
}
struct MarkReadResponse: Decodable { let ok: Bool; let unread: Int?; let error: String? }
struct CreatePostResponse: Decodable { let ok: Bool; let post: APIPost?; let error: String? }

private let isoFormatter: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return f
}()

func isTaskCancellation(_ error: Error) -> Bool {
    if error is CancellationError { return true }
    if let urlError = error as? URLError, urlError.code == .cancelled { return true }
    if let apiError = error as? APIError, case .network(let message) = apiError {
        return message.lowercased().contains("cancel")
    }
    return Task.isCancelled
}

extension APIPost {
    func merged(with newer: APIPost) -> APIPost {
        APIPost(
            id: newer.id,
            content: newer.content,
            image_url: newer.image_url,
            created_at: newer.created_at,
            url: newer.url,
            author: newer.author,
            likes: newer.likes,
            comments: newer.comments,
            liked: newer.liked,
            reposts: newer.reposts ?? reposts,
            reposted: newer.reposted ?? reposted,
            reposted_by: newer.reposted_by ?? reposted_by
        )
    }
}

func mergePosts(base: [APIPost], incoming: [APIPost]) -> [APIPost] {
    var result: [APIPost] = []
    var indexById: [Int: Int] = [:]
    for post in base + incoming {
        if let index = indexById[post.id] {
            result[index] = result[index].merged(with: post)
        } else {
            indexById[post.id] = result.count
            result.append(post)
        }
    }
    return result
}

extension Notification.Name {
    static let newPostCreated = Notification.Name("newPostCreated")
    static let notificationsChanged = Notification.Name("notificationsChanged")
}

extension String {
    var formattedDate: String {
        if let d = isoFormatter.date(from: self) {
            let out = DateFormatter()
            out.dateStyle = .medium
            out.timeStyle = .short
            return out.string(from: d)
        }
        return String(prefix(10))
    }

    var formattedDay: String {
        if let d = isoFormatter.date(from: self) {
            let out = DateFormatter()
            out.dateStyle = .medium
            out.timeStyle = .none
            return out.string(from: d)
        }
        return String(prefix(10))
    }

    var formattedRelative: String {
        guard let d = isoFormatter.date(from: self) else { return String(prefix(10)) }
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: d, relativeTo: Date())
    }

    var formattedDateOrRelative: String {
        let rel = UserDefaults.standard.bool(forKey: "relativeDates")
        return rel ? formattedRelative : formattedDate
    }
}
