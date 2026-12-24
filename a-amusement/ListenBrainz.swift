//
//  ListenBrainz.swift
//  a-amusement
//

import Foundation

struct ListenBrainzTrack {
    let trackName: String
    let artistName: String
    let releaseName: String?
}

enum ListenBrainz {
    static func validate(token: String) async throws -> String {
        guard let url = URL(string: "https://api.listenbrainz.org/1/validate-token") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.setValue("Token \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (object["valid"] as? Bool) == true,
              let username = object["user_name"] as? String, !username.isEmpty else {
            throw URLError(.userAuthenticationRequired)
        }
        return username
    }

    static func currentlyPlaying(token: String) async throws -> ListenBrainzTrack? {
        let username = try await validate(token: token)
        guard let url = URL(string: "https://api.listenbrainz.org/1/user/\(username)/playing-now") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = object["payload"] as? [String: Any],
              let listens = payload["listens"] as? [[String: Any]],
              let first = listens.first,
              let metadata = first["track_metadata"] as? [String: Any],
              let trackName = metadata["track_name"] as? String,
              let artistName = metadata["artist_name"] as? String else {
            return nil
        }
        let releaseName = metadata["release_name"] as? String
        return ListenBrainzTrack(trackName: trackName, artistName: artistName, releaseName: releaseName)
    }

    static func recentSongs(token: String, count: Int = 10) async throws -> [ListenBrainzTrack] {
        let username = try await validate(token: token)
        guard let url = URL(string: "https://api.listenbrainz.org/1/user/\(username)/listens?count=\(count)") else {
            throw URLError(.badURL)
        }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = object["payload"] as? [String: Any],
              let listens = payload["listens"] as? [[String: Any]] else {
            return []
        }
        var result: [ListenBrainzTrack] = []
        for listen in listens {
            guard let metadata = listen["track_metadata"] as? [String: Any],
                  let trackName = metadata["track_name"] as? String,
                  let artistName = metadata["artist_name"] as? String else { continue }
            let releaseName = metadata["release_name"] as? String
            result.append(ListenBrainzTrack(trackName: trackName, artistName: artistName, releaseName: releaseName))
        }
        var seen = Set<String>()
        var unique: [ListenBrainzTrack] = []
        for t in result {
            let key = "\(t.trackName)|\(t.artistName)"
            if seen.contains(key) { continue }
            seen.insert(key)
            unique.append(t)
        }
        return unique
    }

    static func spotifySearchURL(for track: ListenBrainzTrack) -> URL? {
        let query = "\(track.trackName) \(track.artistName)"
        var components = URLComponents(string: "https://open.spotify.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: query)]
        return components?.url
    }
}
