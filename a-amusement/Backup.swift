//
//  Backup.swift
//  a-amusement
//

import CryptoKit
import Foundation
import SwiftUI
import UIKit

enum BackupManager {
    static let settingKeys: [String] = [
        "accentB","accentG","accentR","animationSpeed","animationsEnabled",
        "appearance","backgroundStyle","commentAnimations","commentFont",
        "commentFontScale","compactCards","confirmDeleteComment","confirmDeletePost",
        "confirmLogout","defaultSearchType","feedPageSize","feedTabIcon","feedTabLabel","gradientIntensity",
        "hapticStrength","hapticsEnabled","hideLikeCounts","imageCornerRadius","imageMaxHeight",
        "latestReleaseName","latestReleaseTag","latestReleaseURL","likeAnimations","listenBrainzSpotify","listenBrainzToken",
        "notificationBadge","notificationPreview","notificationSound",
        "notificationsPageSize","notifyComments","notifyFollows","notifyLikes",
        "notifyMentions","notifyPosts","notifyReleases","notifyReposts",
        "pollIntervalMinutes","postAnimations","postCornerRadius","postFont",
        "postFontScale","postLineSpacing","postSignature","relativeDates","rememberLastTab",
        "repostAnimations","searchAutoFocus","searchLimit","showAvatarsInFeed",
        "showBio","showCommentCount","showDisplayNameInPosts","showJoinDate",
        "showLinkPreviews","showPostImages","showProfileStats","showRepostButton","showRepostedBy",
        "showShareButton","showShareOnCards","showStreakBar","showTimestamps",
        "showTrendsInSearch","tabBarFont","tabBarFontScale","tabBarLabels",
        "tabBarSwipe","theme","titleFont","titleFontScale","trendsLimit","uiFont","uiFontScale","usernameFont","usernameFontScale"
    ]

    static func makeBackup(passphrase: String) throws -> Data {
        var settings: [String: Any] = [:]
        for key in settingKeys {
            if let value = UserDefaults.standard.object(forKey: key) {
                settings[key] = value
            }
        }
        if let customFonts = UserDefaults.standard.data(forKey: "customFonts") {
            settings["customFonts"] = customFonts
        }
        let draftsData = UserDefaults.standard.data(forKey: "postDrafts")

        let accountsData = UserDefaults.standard.data(forKey: "savedAccounts")
        let accounts: [SavedAccount]
        if let data = accountsData,
           let decoded = try? JSONDecoder().decode([SavedAccount].self, from: data) {
            accounts = decoded
        } else {
            accounts = []
        }

        var tokens: [String: String] = [:]
        for account in accounts {
            if let token = KeychainHelper.load(account: "token_\(account.username)") {
                tokens[account.username] = token
            }
        }
        let tokensData = try JSONEncoder().encode(tokens)

        let payload: [String: Any] = [
            "version": 1,
            "createdAt": ISO8601DateFormatter().string(from: Date()),
            "settings": settings,
            "accountsData": accountsData ?? Data(),
            "tokensData": tokensData,
            "draftsData": draftsData ?? Data(),
            "guestMode": UserDefaults.standard.bool(forKey: "guestMode")
        ]

        let plistData = try PropertyListSerialization.data(
            fromPropertyList: payload, format: .binary, options: 0
        )

        let key = SymmetricKey(data: SHA256.hash(data: Data(passphrase.utf8)))
        let sealed = try AES.GCM.seal(plistData, using: key)
        guard let combined = sealed.combined else {
            throw NSError(domain: "Backup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not seal the backup."])
        }
        return combined
    }

    static func restore(from data: Data, passphrase: String) throws {
        let key = SymmetricKey(data: SHA256.hash(data: Data(passphrase.utf8)))
        let box = try AES.GCM.SealedBox(combined: data)
        let plain = try AES.GCM.open(box, using: key)

        guard let payload = try PropertyListSerialization.propertyList(
            from: plain, format: nil
        ) as? [String: Any] else {
            throw NSError(domain: "Backup", code: 2, userInfo: [NSLocalizedDescriptionKey: "Bad backup file."])
        }

        if let settings = payload["settings"] as? [String: Any] {
            for (k, v) in settings {
                UserDefaults.standard.set(v, forKey: k)
            }
        }

        if let accountsData = payload["accountsData"] as? Data, !accountsData.isEmpty {
            UserDefaults.standard.set(accountsData, forKey: "savedAccounts")
        }
        if let draftsData = payload["draftsData"] as? Data, !draftsData.isEmpty {
            UserDefaults.standard.set(draftsData, forKey: "postDrafts")
        }
        if let tokensData = payload["tokensData"] as? Data,
           let tokens = try? JSONDecoder().decode([String: String].self, from: tokensData) {
            for (username, token) in tokens {
                KeychainHelper.save(token, account: "token_\(username)")
            }
        }
        if let guestMode = payload["guestMode"] as? Bool {
            UserDefaults.standard.set(guestMode, forKey: "guestMode")
        }
    }
}

enum BackupPassphraseStore {
    static let key = "aamubackupPassphrase"

    static func generate() -> String {
        let chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*()-_=+[]{}"
        return String((0..<32).map { _ in chars.randomElement()! })
    }

    static func save(_ passphrase: String) {
        let store = NSUbiquitousKeyValueStore.default
        store.set(passphrase, forKey: key)
        store.synchronize()
        UserDefaults.standard.set(passphrase, forKey: key)
    }

    static func load() -> String? {
        let store = NSUbiquitousKeyValueStore.default
        if let value = store.string(forKey: key) { return value }
        return UserDefaults.standard.string(forKey: key)
    }
}
