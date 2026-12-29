//
//  APIClient.swift
//  a-amusement
//

import Foundation

struct APIClient {
    static let base = URL(string: "https://app.a-amu.uk/api/v1")!

    // MARK: - helpers

    private static func makeRequest(path: String, method: String, token: String?, body: Data? = nil, contentType: String? = nil) -> URLRequest {
        // Build the URL manually so query strings are not percent-encoded into the path.
        let parts = path.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false)
        let pathPart = String(parts.first ?? "")
        var url = base
        for segment in pathPart.split(separator: "/") where !segment.isEmpty {
            url = url.appendingPathComponent(String(segment))
        }
        if parts.count == 2 {
            var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)!
            comps.percentEncodedQuery = String(parts[1])
            url = comps.url ?? url
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        if let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let ct = contentType { req.setValue(ct, forHTTPHeaderField: "Content-Type") }
        req.httpBody = body
        return req
    }

    private static func data(for req: URLRequest) async throws -> Data {
        let (data, resp): (Data, URLResponse)
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        guard let http = resp as? HTTPURLResponse else { throw APIError.network("Bad response.") }
        if !(200..<300).contains(http.statusCode) {
            // try to parse error
            var msg: String?
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                msg = obj["error"] as? String
            }
            throw APIError.badStatus(http.statusCode, msg)
        }
        return data
    }

    private static func json<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIError.decoding(error.localizedDescription)
        }
    }

    // MARK: - account

    static func me(token: String) async throws -> APIUser {
        let data = try await data(for: makeRequest(path: "me", method: "GET", token: token))
        let r = try json(MeResponse.self, from: data)
        guard r.ok, let u = r.user else { throw APIError.badStatus(401, r.error) }
        return u
    }

    static func user(username: String, token: String? = nil) async throws -> APIUser {
        let data = try await data(for: makeRequest(path: "users/\(username)", method: "GET", token: token))
        let r = try json(UserResponse.self, from: data)
        guard r.ok, let u = r.user else { throw APIError.badStatus(404, r.error) }
        return u
    }

    // MARK: - follows

    static func follow(token: String, username: String) async throws -> (following: Bool, followers: Int) {
        let data = try await data(for: makeRequest(path: "users/\(username)/follow", method: "POST", token: token))
        let r = try json(FollowResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.following ?? true, r.followers ?? 0)
    }

    static func unfollow(token: String, username: String) async throws -> (following: Bool, followers: Int) {
        let data = try await data(for: makeRequest(path: "users/\(username)/follow", method: "DELETE", token: token))
        let r = try json(FollowResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.following ?? false, r.followers ?? 0)
    }

    static func followers(username: String, limit: Int = 50) async throws -> [APIUser] {
        let data = try await data(for: makeRequest(path: "users/\(username)/followers?limit=\(limit)", method: "GET", token: nil))
        let r = try json(FollowersResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r.users ?? []
    }

    static func following(username: String, limit: Int = 50) async throws -> [APIUser] {
        let data = try await data(for: makeRequest(path: "users/\(username)/following?limit=\(limit)", method: "GET", token: nil))
        let r = try json(FollowersResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r.users ?? []
    }

    static func userPosts(username: String, limit: Int = 20, cursor: String? = nil) async throws -> (posts: [APIPost], next: String?) {
        var path = "posts?username=\(username)&limit=\(limit)"
        if let c = cursor { path += "&cursor=\(c.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? c)" }
        let data = try await data(for: makeRequest(path: path, method: "GET", token: nil))
        let r = try json(PostsResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.posts ?? [], r.next_cursor)
    }

    // MARK: - feed

    static func feed(limit: Int = 20, cursor: String? = nil, username: String? = nil, following: Bool = false, token: String? = nil) async throws -> (posts: [APIPost], next: String?) {
        var path = "posts?limit=\(limit)"
        if let u = username { path += "&username=\(u)" }
        if following { path += "&following=1" }
        if let c = cursor { path += "&cursor=\(c.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? c)" }
        let data = try await data(for: makeRequest(path: path, method: "GET", token: token))
        let r = try json(PostsResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.posts ?? [], r.next_cursor)
    }

    static func post(id: Int) async throws -> APIPost {
        let data = try await data(for: makeRequest(path: "posts/\(id)", method: "GET", token: nil))
        let r = try json(PostResponse.self, from: data)
        guard r.ok, let p = r.post else { throw APIError.badStatus(404, r.error) }
        return p
    }

    static func createPost(token: String, content: String, image: Data?, filename: String?) async throws -> APIPost {
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()
        func append(_ s: String) { body.append(Data(s.utf8)) }
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"content\"\r\n\r\n")
        append("\(content)\r\n")
        if let img = image {
            let name = filename ?? "photo.jpg"
            let mime = mimeFor(filename: name)
            append("--\(boundary)\r\n")
            append("Content-Disposition: form-data; name=\"image\"; filename=\"\(name)\"\r\n")
            append("Content-Type: \(mime)\r\n\r\n")
            body.append(img)
            append("\r\n")
        }
        append("--\(boundary)--\r\n")

        var req = URLRequest(url: base.appendingPathComponent("posts"))
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.httpBody = body

        let data = try await data(for: req)
        let r = try json(CreatePostResponse.self, from: data)
        guard r.ok, let p = r.post else { throw APIError.badStatus(400, r.error) }
        return p
    }

    static func deletePost(token: String, id: Int) async throws {
        let data = try await data(for: makeRequest(path: "posts/\(id)", method: "DELETE", token: token))
        let r = try json(DeleteResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
    }

    // MARK: - comments

    static func comments(postId: Int) async throws -> [APIComment] {
        let data = try await data(for: makeRequest(path: "posts/\(postId)/comments", method: "GET", token: nil))
        let r = try json(CommentsResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r.comments ?? []
    }

    static func addComment(token: String, postId: Int, content: String) async throws -> APIComment {
        let body = try JSONSerialization.data(withJSONObject: ["content": content])
        let data = try await data(for: makeRequest(path: "posts/\(postId)/comments", method: "POST", token: token, body: body, contentType: "application/json"))
        let r = try json(CommentResponse.self, from: data)
        guard r.ok, let c = r.comment else { throw APIError.badStatus(400, r.error) }
        return c
    }

    static func deleteComment(token: String, id: Int) async throws {
        let data = try await data(for: makeRequest(path: "comments/\(id)", method: "DELETE", token: token))
        let r = try json(DeleteResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
    }

    // MARK: - likes

    static func like(token: String, postId: Int) async throws -> (liked: Bool, likes: Int) {
        let data = try await data(for: makeRequest(path: "posts/\(postId)/like", method: "POST", token: token))
        let r = try json(LikeResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.liked ?? true, r.likes ?? 0)
    }

    static func unlike(token: String, postId: Int) async throws -> (liked: Bool, likes: Int) {
        let data = try await data(for: makeRequest(path: "posts/\(postId)/like", method: "DELETE", token: token))
        let r = try json(LikeResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.liked ?? false, r.likes ?? 0)
    }

    // MARK: - reposts

    static func repost(token: String, postId: Int) async throws -> (reposted: Bool, reposts: Int) {
        let data = try await data(for: makeRequest(path: "posts/\(postId)/repost", method: "POST", token: token))
        let r = try json(RepostResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.reposted ?? r.post?.isReposted ?? true, r.reposts ?? r.post?.repostCount ?? 1)
    }

    static func unrepost(token: String, postId: Int) async throws -> (reposted: Bool, reposts: Int) {
        let data = try await data(for: makeRequest(path: "posts/\(postId)/repost", method: "DELETE", token: token))
        let r = try json(RepostResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return (r.reposted ?? r.post?.isReposted ?? false, r.reposts ?? r.post?.repostCount ?? 0)
    }

    // MARK: - search

    static func search(q: String, type: String = "all", limit: Int = 20, cursor: String? = nil) async throws -> SearchResponse {
        var path = "search?q=\(q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q)&type=\(type)&limit=\(limit)"
        if let c = cursor { path += "&cursor=\(c.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? c)" }
        let data = try await data(for: makeRequest(path: path, method: "GET", token: nil))
        let r = try json(SearchResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r
    }

    // MARK: - trends

    static func trends(limit: Int = 10) async throws -> [Trend] {
        let data = try await data(for: makeRequest(path: "trends?limit=\(limit)", method: "GET", token: nil))
        let r = try json(TrendsResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r.trends ?? []
    }

    // MARK: - notifications

    static func notifications(token: String, after: Int? = nil, limit: Int = 20) async throws -> (unread: Int, latestId: Int, items: [APINotification]) {
        var path = "notifications?limit=\(limit)"
        if let a = after { path += "&after=\(a)" }
        let data = try await data(for: makeRequest(path: path, method: "GET", token: token))
        let r = try json(NotificationsResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(401, r.error) }
        return (r.unread ?? 0, r.latest_id ?? 0, r.notifications ?? [])
    }

    static func markRead(token: String, upTo: Int? = nil) async throws -> Int {
        var obj: [String: Any] = [:]
        if let u = upTo { obj["up_to"] = u }
        let body = try JSONSerialization.data(withJSONObject: obj)
        let data = try await data(for: makeRequest(path: "notifications/read", method: "POST", token: token, body: body, contentType: "application/json"))
        let r = try json(MarkReadResponse.self, from: data)
        guard r.ok else { throw APIError.badStatus(400, r.error) }
        return r.unread ?? 0
    }

    // MARK: - mime

    private static func mimeFor(filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        switch ext {
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        default: return "image/jpeg"
        }
    }
}
