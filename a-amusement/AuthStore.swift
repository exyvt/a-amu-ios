//
//  AuthStore.swift
//  a-amusement
//

import Combine
import Foundation
import SwiftUI

struct SavedAccount: Codable, Identifiable, Hashable {
    let username: String
    var avatar_url: String? = nil
    var id: String { username }
    var avatarURL: URL? { URLHelper.resolve(avatar_url) }
}

@MainActor
final class AuthStore: ObservableObject {
    @Published var token: String?
    @Published var user: APIUser?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var savedAccounts: [SavedAccount] = []
    @Published var isGuest: Bool = UserDefaults.standard.bool(forKey: "guestMode")
    @Published var gate: GatePrompt?
    @Published var justLoggedInUsername: String? = nil

    struct GatePrompt: Identifiable {
        let id = UUID()
        let message: String
    }

    private let legacyTokenAccount = "api_token"

    init() {
        // migrate legacy single token
        if let legacy = KeychainHelper.load(account: legacyTokenAccount) {
            // try to resolve username later; store under a temp key until refresh
            KeychainHelper.save(legacy, account: "token_pending")
            KeychainHelper.delete(account: legacyTokenAccount)
        }
        loadSavedAccounts()
        if let first = savedAccounts.first {
            switchAccount(to: first.username)
        } else {
            // pending migration: try token_pending
            if let t = KeychainHelper.load(account: "token_pending") {
                Task {
                    do {
                        let u = try await APIClient.me(token: t)
                        KeychainHelper.save(t, account: "token_\(u.username)")
                        KeychainHelper.delete(account: "token_pending")
                        savedAccounts = [SavedAccount(username: u.username, avatar_url: u.avatar_url)]
                        persistAccounts()
                        token = t
                        user = u
                        UserDefaults.standard.set(u.username, forKey: "activeUsername")
                    } catch let e as APIError {
                        switch e {
                        case .badStatus(let code, _):
                            if code == 401 || code == 403 {
                                KeychainHelper.delete(account: "token_pending")
                            }
                        default:
                            break
                        }
                    } catch {
                        // Keep the pending token for a later retry.
                    }
                }
            }
        }
    }

    var isLoggedIn: Bool { token != nil && user != nil }
    var isLoggedInTokenOnly: Bool { token != nil }
    var hasAccess: Bool { isLoggedIn || isGuest }

    // MARK: - guest mode

    func continueAsGuest() {
        UserDefaults.standard.set(true, forKey: "guestMode")
        isGuest = true
    }

    func exitGuestMode() {
        UserDefaults.standard.set(false, forKey: "guestMode")
        isGuest = false
        gate = nil
    }

    func promptLogin(_ message: String) {
        gate = GatePrompt(message: message)
    }

    private func finishLogin(token t: String, user u: APIUser) {
        registerAccount(username: u.username, token: t, avatarURL: u.avatar_url)
        token = t
        user = u
        UserDefaults.standard.set(u.username, forKey: "activeUsername")
        exitGuestMode()
        justLoggedInUsername = u.username
    }

    // MARK: - accounts persistence

    func reloadSavedAccounts() {
        loadSavedAccounts()
        isGuest = UserDefaults.standard.bool(forKey: "guestMode")
        if let active = UserDefaults.standard.string(forKey: "activeUsername"),
           savedAccounts.contains(where: { $0.username == active }) {
            switchAccount(to: active)
        } else if let first = savedAccounts.first {
            switchAccount(to: first.username)
        }
    }

    private func loadSavedAccounts() {
        if let data = UserDefaults.standard.data(forKey: "savedAccounts"),
           let list = try? JSONDecoder().decode([SavedAccount].self, from: data) {
            savedAccounts = list
        }
    }

    private func persistAccounts() {
        if let data = try? JSONEncoder().encode(savedAccounts) {
            UserDefaults.standard.set(data, forKey: "savedAccounts")
        }
    }

    private func registerAccount(username: String, token: String, avatarURL: String? = nil) {
        KeychainHelper.save(token, account: "token_\(username)")
        if let idx = savedAccounts.firstIndex(where: { $0.username == username }) {
            if let avatarURL { savedAccounts[idx].avatar_url = avatarURL }
        } else {
            savedAccounts.append(SavedAccount(username: username, avatar_url: avatarURL))
        }
        persistAccounts()
    }

    /// Refresh the saved avatar for every stored account (used by the account switcher).
    func refreshAvatars() async {
        var changed = false
        for acc in savedAccounts {
            guard let t = KeychainHelper.load(account: "token_\(acc.username)") else { continue }
            if let u = try? await APIClient.me(token: t), let idx = savedAccounts.firstIndex(where: { $0.username == acc.username }) {
                if savedAccounts[idx].avatar_url != u.avatar_url {
                    savedAccounts[idx].avatar_url = u.avatar_url
                    changed = true
                }
            }
        }
        if changed { persistAccounts() }
    }

    func switchAccount(to username: String) {
        guard let t = KeychainHelper.load(account: "token_\(username)") else { return }
        token = t
        UserDefaults.standard.set(username, forKey: "activeUsername")
        exitGuestMode()
        Task { await refreshUser() }
    }

    func removeAccount(username: String) {
        KeychainHelper.delete(account: "token_\(username)")
        savedAccounts.removeAll { $0.username == username }
        persistAccounts()
        if user?.username == username {
            logoutCurrent()
            if let next = savedAccounts.first {
                switchAccount(to: next.username)
            }
        }
    }

    // MARK: - token login

    func loginWithToken(_ raw: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { errorMessage = "Enter a token."; return }
        do {
            let u = try await APIClient.me(token: t)
            finishLogin(token: t, user: u)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - email + password login

    func loginWithEmailPassword(email: String, password: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let sessionOK = try await webLogin(email: email, password: password)
            guard sessionOK else { throw APIError.network("Login failed. Check your email and password.") }
            let t = try await mintTokenFromSession()
            let u = try await APIClient.me(token: t)
            finishLogin(token: t, user: u)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func webLogin(email: String, password: String) async throws -> Bool {
        guard let loginURL = URL(string: "https://app.a-amu.uk/login.php") else { return false }
        let (data, _) = try await URLSession.shared.data(from: loginURL)
        let html = String(data: data, encoding: .utf8) ?? ""
        guard let csrf = extractCSRF(from: html) else { return false }

        var req = URLRequest(url: loginURL)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = "_csrf=\(csrf.urlEncoded)&email=\(email.urlEncoded)&password=\(password.urlEncoded)"
        req.httpBody = Data(body.utf8)
        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { return false }
        if let url = http.url, url.path.contains("login.php") { return false }
        if let cookies = HTTPCookieStorage.shared.cookies(for: loginURL), cookies.contains(where: { $0.name == "aa_sid" }) {
            if let url = http.url, !url.path.contains("login") { return true }
        }
        return (http.statusCode == 200 && (http.url?.path.contains("login") == false))
    }

    private func mintTokenFromSession() async throws -> String {
        guard let settingsURL = URL(string: "https://app.a-amu.uk/settings.php") else { throw APIError.network("Bad URL") }
        let (data, _) = try await URLSession.shared.data(from: settingsURL)
        let html = String(data: data, encoding: .utf8) ?? ""
        guard let csrf = extractCSRF(from: html) else { throw APIError.network("Could not read settings.") }

        var req = URLRequest(url: settingsURL)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data("_csrf=\(csrf.urlEncoded)&action=create_token".utf8)

        let (respData, _) = try await URLSession.shared.data(for: req)
        let respHtml = String(data: respData, encoding: .utf8) ?? ""
        guard let token = extractToken(from: respHtml) else { throw APIError.network("Could not create a token. Try creating one in Settings on the website.") }
        return token
    }

    private func extractCSRF(from html: String) -> String? {
        if let r = html.range(of: "name=\"_csrf\" value=\"([a-f0-9]+)\"", options: .regularExpression) {
            let sub = html[r]
            if let v = sub.range(of: "value=\"([a-f0-9]+)\"", options: .regularExpression) {
                let s = String(sub[v])
                return s.replacingOccurrences(of: "value=\"", with: "").replacingOccurrences(of: "\"", with: "")
            }
        }
        if let r = html.range(of: "csrf-token\" content=\"([a-f0-9]+)\"", options: .regularExpression) {
            let sub = String(html[r])
            if let eq = sub.range(of: "content=\"") {
                let rest = sub[eq.upperBound...]
                if let end = rest.firstIndex(of: "\"") { return String(rest[..<end]) }
            }
        }
        return nil
    }

    private func extractToken(from html: String) -> String? {
        if let r = html.range(of: "aa_[a-zA-Z0-9]+", options: .regularExpression) {
            return String(html[r])
        }
        return nil
    }

    // MARK: - session

    func refreshUser() async {
        guard let t = token else { return }
        do {
            let u = try await APIClient.me(token: t)
            user = u
            registerAccount(username: u.username, token: t, avatarURL: u.avatar_url)
            UserDefaults.standard.set(u.username, forKey: "activeUsername")
        } catch let e as APIError {
            // Keep credentials when the device is offline or the server is unreachable.
            // Only drop the session when the server clearly rejects the token.
            switch e {
            case .badStatus(let code, _):
                if code == 401 || code == 403 {
                    logoutCurrent()
                }
            case .network:
                break
            default:
                break
            }
        } catch {
            // Unknown error: keep credentials and try again later.
        }
    }

    /// Try to restore a saved session once the device is online again.
    func restoreSessionIfNeeded() async {
        if token != nil {
            if user == nil { await refreshUser() }
            return
        }
        loadSavedAccounts()
        if let active = UserDefaults.standard.string(forKey: "activeUsername"),
           savedAccounts.contains(where: { $0.username == active }) {
            switchAccount(to: active)
            return
        }
        if let first = savedAccounts.first {
            switchAccount(to: first.username)
        }
    }

    func logoutCurrent() {
        if let u = user {
            KeychainHelper.delete(account: "token_\(u.username)")
            savedAccounts.removeAll { $0.username == u.username }
            persistAccounts()
        } else if let t = token {
            // unknown
        }
        token = nil
        user = nil
        if let next = savedAccounts.first {
            switchAccount(to: next.username)
        } else {
            UserDefaults.standard.removeObject(forKey: "activeUsername")
        }
    }

    func logout() {
        if isGuest {
            exitGuestMode()
            return
        }
        logoutCurrent()
    }
}

private extension String {
    var urlEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? self
    }
}