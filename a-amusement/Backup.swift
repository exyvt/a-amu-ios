//
//  Backup.swift
//  a-amusement
//

import CoreText
import CryptoKit
import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

extension UTType {
    static let aamuBackup = UTType(exportedAs: "exyvt.a-amusement.backup", conformingTo: .data)
}

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.aamuBackup] }
    static var writableContentTypes: [UTType] { [.aamuBackup] }

    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

enum BackupManager {
    /// New backups carry their own key in the file, so no passphrase is needed.
    /// Format: magic (8 bytes) + key (32 bytes) + AES-GCM combined box.
    private static let magic = Data("AAMUBK2".utf8)
    private static let keyLength = 32
    private static let streakPrefix = "streakDays_"

    private static var fontsFolder: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Fonts", isDirectory: true)
    }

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

    private static func makePayload() throws -> Data {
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

        // Move device-local state so a backup works on any device.
        var streaks: [String: [String]] = [:]
        for (key, value) in UserDefaults.standard.dictionaryRepresentation() where key.hasPrefix(streakPrefix) {
            if let days = value as? [String] {
                streaks[String(key.dropFirst(streakPrefix.count))] = days
            }
        }

        var fontFiles: [String: Data] = [:]
        if let files = try? FileManager.default.contentsOfDirectory(at: fontsFolder, includingPropertiesForKeys: nil) {
            for file in files {
                if let data = try? Data(contentsOf: file) {
                    fontFiles[file.lastPathComponent] = data
                }
            }
        }

        let payload: [String: Any] = [
            "version": 3,
            "createdAt": ISO8601DateFormatter().string(from: Date()),
            "settings": settings,
            "accountsData": accountsData ?? Data(),
            "tokensData": tokensData,
            "draftsData": draftsData ?? Data(),
            "guestMode": UserDefaults.standard.bool(forKey: "guestMode"),
            "activeUsername": UserDefaults.standard.string(forKey: "activeUsername") ?? "",
            "lastTab": UserDefaults.standard.string(forKey: "lastTab") ?? "",
            "streaks": streaks,
            "fontFiles": fontFiles
        ]

        return try PropertyListSerialization.data(
            fromPropertyList: payload, format: .binary, options: 0
        )
    }

    /// Seamless backup. No passphrase needed to create or restore it.
    static func makeBackup() throws -> Data {
        let plistData = try makePayload()
        let key = SymmetricKey(size: .bits256)
        let keyData = key.withUnsafeBytes { Data($0) }
        let sealed = try AES.GCM.seal(plistData, using: key)
        guard let combined = sealed.combined else {
            throw NSError(domain: "Backup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create the backup."])
        }
        var out = magic
        out.append(keyData)
        out.append(combined)
        return out
    }

    /// Legacy passphrase backup, kept only to restore old files.
    static func makeBackup(passphrase: String) throws -> Data {
        let plistData = try makePayload()
        let key = SymmetricKey(data: SHA256.hash(data: Data(passphrase.utf8)))
        let sealed = try AES.GCM.seal(plistData, using: key)
        guard let combined = sealed.combined else {
            throw NSError(domain: "Backup", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create the backup."])
        }
        return combined
    }

    /// Restore without a passphrase. Old passphrase backups are opened with the
    /// saved passphrase when it is still on this device.
    static func restore(from data: Data) throws {
        if data.starts(with: magic) {
            let start = magic.count
            guard data.count > start + keyLength else {
                throw NSError(domain: "Backup", code: 2, userInfo: [NSLocalizedDescriptionKey: "This backup file is damaged."])
            }
            let keyData = data.subdata(in: start..<(start + keyLength))
            let combined = data.subdata(in: (start + keyLength)..<data.count)
            let key = SymmetricKey(data: keyData)
            do {
                let box = try AES.GCM.SealedBox(combined: combined)
                let plain = try AES.GCM.open(box, using: key)
                try apply(plain: plain)
                return
            } catch {
                throw NSError(domain: "Backup", code: 2, userInfo: [NSLocalizedDescriptionKey: "This backup file is damaged or incomplete."])
            }
        }

        // Legacy file: try the passphrase saved on this device.
        if let saved = BackupPassphraseStore.load(), !saved.isEmpty {
            try restore(from: data, passphrase: saved)
            return
        }
        throw NSError(domain: "Backup", code: 3, userInfo: [NSLocalizedDescriptionKey: "This is an old backup that needs its passphrase. Create a new backup in Settings to get one that restores without a passphrase."])
    }

    static func restore(from data: Data, passphrase: String) throws {
        let key = SymmetricKey(data: SHA256.hash(data: Data(passphrase.utf8)))
        do {
            let box = try AES.GCM.SealedBox(combined: data)
            let plain = try AES.GCM.open(box, using: key)
            try apply(plain: plain)
        } catch {
            throw NSError(domain: "Backup", code: 4, userInfo: [NSLocalizedDescriptionKey: "That passphrase did not open this backup."])
        }
    }

    private static func apply(plain: Data) throws {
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
            // Clear tokens of the accounts on this device before overwriting them.
            if let oldData = UserDefaults.standard.data(forKey: "savedAccounts"),
               let oldAccounts = try? JSONDecoder().decode([SavedAccount].self, from: oldData) {
                for account in oldAccounts {
                    KeychainHelper.delete(account: "token_\(account.username)")
                }
            }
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

        // Active account and last tab.
        if let active = payload["activeUsername"] as? String {
            if active.isEmpty {
                UserDefaults.standard.removeObject(forKey: "activeUsername")
            } else {
                UserDefaults.standard.set(active, forKey: "activeUsername")
            }
        }
        if let tab = payload["lastTab"] as? String {
            if tab.isEmpty {
                UserDefaults.standard.removeObject(forKey: "lastTab")
            } else {
                UserDefaults.standard.set(tab, forKey: "lastTab")
            }
        }

        // Streak days per account.
        if let streaks = payload["streaks"] as? [String: [String]] {
            for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix(streakPrefix) {
                UserDefaults.standard.removeObject(forKey: key)
            }
            for (username, days) in streaks {
                UserDefaults.standard.set(days, forKey: "\(streakPrefix)\(username)")
            }
        }

        // Custom font files.
        if let fontFiles = payload["fontFiles"] as? [String: Data], !fontFiles.isEmpty {
            try? FileManager.default.createDirectory(at: fontsFolder, withIntermediateDirectories: true)
            for (name, data) in fontFiles {
                let safeName = (name as NSString).lastPathComponent
                guard !safeName.isEmpty else { continue }
                let dest = fontsFolder.appendingPathComponent(safeName)
                try? data.write(to: dest, options: .atomic)
                CTFontManagerRegisterFontsForURL(dest as CFURL, .persistent, nil)
            }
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
