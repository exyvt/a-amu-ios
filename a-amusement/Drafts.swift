//
//  Drafts.swift
//  a-amusement
//

import Foundation
import SwiftUI

struct PostDraft: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var text: String
    var imageData: Data?
    var includeSpotify: Bool = true
    var schedulePost: Bool = false
    var scheduleDate: Date?
    var createdAt: Date = Date()
}

enum DraftStore {
    private static let key = "postDrafts"

    static func load() -> [PostDraft] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([PostDraft].self, from: data) else {
            return []
        }
        return list.sorted { $0.createdAt > $1.createdAt }
    }

    static func save(_ drafts: [PostDraft]) {
        if let data = try? JSONEncoder().encode(drafts) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func add(_ draft: PostDraft) {
        var list = load()
        list.insert(draft, at: 0)
        save(list)
    }

    static func remove(id: UUID) {
        var list = load()
        list.removeAll { $0.id == id }
        save(list)
    }

    static func update(_ draft: PostDraft) {
        var list = load()
        if let idx = list.firstIndex(where: { $0.id == draft.id }) {
            list[idx] = draft
        } else {
            list.insert(draft, at: 0)
        }
        save(list)
    }
}