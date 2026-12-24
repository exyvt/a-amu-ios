//
//  PostIntent.swift
//  a-amusement
//

import AppIntents
import Foundation

enum AAIntentError: LocalizedError {
    case emptyText
    case notLoggedIn

    var errorDescription: String? {
        switch self {
        case .emptyText: return "The post text is empty."
        case .notLoggedIn: return "Log in to a-amusement first."
        }
    }
}

/// Siri and Shortcuts action: posts the given text to the active account.
struct PostToAAmusementIntent: AppIntent {
    static var title: LocalizedStringResource = "Post on a-amusement"
    static var description = IntentDescription("Posts the given text to your a-amusement account.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Text")
    var text: String

    static var parameterSummary: some ParameterSummary {
        Summary("Post \(\.$text) on a-amusement")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AAIntentError.emptyText }
        guard let token = Self.activeToken() else { throw AAIntentError.notLoggedIn }
        _ = try await APIClient.createPost(token: token, content: trimmed, image: nil, filename: nil)
        NotificationCenter.default.post(name: .newPostCreated, object: nil)
        return .result(dialog: "Posted to a-amusement.")
    }

    @MainActor
    static func activeToken() -> String? {
        let defaults = UserDefaults.standard
        if let active = defaults.string(forKey: "activeUsername"),
           let token = KeychainHelper.load(account: "token_\(active)") {
            return token
        }
        if let data = defaults.data(forKey: "savedAccounts"),
           let list = try? JSONDecoder().decode([SavedAccount].self, from: data) {
            for acc in list {
                if let token = KeychainHelper.load(account: "token_\(acc.username)") {
                    return token
                }
            }
        }
        return KeychainHelper.load(account: "token_pending")
    }
}

struct AAusementShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PostToAAmusementIntent(),
            phrases: [
                "Post on \(.applicationName)",
                "Post to \(.applicationName)",
                "New post on \(.applicationName)"
            ],
            shortTitle: "Post on a-amusement",
            systemImageName: "square.and.pencil"
        )
    }
}
