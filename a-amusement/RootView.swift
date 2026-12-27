//
//  RootView.swift
//  a-amusement
//

import Combine
import SwiftUI

struct RootView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var streaks: StreakStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSplash = true
    @State private var splashOpacity: Double = 1
    @State private var lastNotifId = 0
    @State private var showWelcome = false
    @State private var welcomeName = ""
    @State private var welcomeAvatar: URL? = nil
    @State private var hadUser = false
    @State private var pendingBackupURL: URL?
    @State private var backupAlertTitle = ""
    @State private var backupAlertMessage = ""
    @State private var showBackupAlert = false
    @StateObject private var network = NetworkMonitor.shared
    @AppStorage("pollIntervalMinutes") private var pollInterval: Int = 1

    private var showGate: Binding<Bool> {
        Binding(
            get: { auth.gate != nil },
            set: { if !$0 { auth.gate = nil } }
        )
    }

    var body: some View {
        ZStack {
            Group {
                if !network.isOnline {
                    OfflineView()
                        .environmentObject(auth)
                } else if auth.hasAccess {
                    MainTabView()
                } else {
                    LoginView()
                }
            }
            if showSplash {
                SplashView()
                    .opacity(splashOpacity)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
            if showWelcome {
                ZStack {
                    Color.black.opacity(0.35).ignoresSafeArea()
                    VStack(spacing: 16) {
                        AsyncImage(url: welcomeAvatar) { img in
                            img.resizable().scaledToFill()
                        } placeholder: {
                            Circle().fill(.gray.opacity(0.3))
                        }
                        .frame(width: 96, height: 96)
                        .clipShape(Circle())
                        Text("Welcome, @\(welcomeName)")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    .padding(32)
                    .glassEffect(.clear, in: .rect(cornerRadius: 24, style: .continuous))
                }
                .transition(.opacity)
            }
        }
        .alert("Log in required", isPresented: showGate) {
            Button("Log in") {
                auth.gate = nil
                auth.exitGuestMode()
            }
            Button("Not now", role: .cancel) {
                auth.gate = nil
            }
        } message: {
            Text(auth.gate?.message ?? "Log in to do this.")
        }
        .task {
            // request notification permissions on launch
            _ = await NotificationService.requestPermission()
            let start = Date()
            let timeout: TimeInterval = 3.0
            while showSplash {
                if auth.hasAccess { break }
                if Date().timeIntervalSince(start) >= timeout { break }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            withAnimation(.easeOut(duration: 0.7)) {
                splashOpacity = 0
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            showSplash = false
        }
        .task {
            // check GitHub for a new release after permission and splash
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            _ = await ReleaseChecker.checkOnLaunch()
        }
        .task(id: auth.user?.username) {
            guard auth.isLoggedIn, let t = auth.token else { return }
            while !Task.isCancelled {
                if UserDefaults.standard.object(forKey: "notifyPosts") as? Bool ?? true {
                    lastNotifId = await NotificationService.poll(token: t, lastId: lastNotifId, username: auth.user?.username)
                }
                let seconds = UInt64(max(1, pollInterval)) * 60_000_000_000
                try? await Task.sleep(nanoseconds: seconds)
            }
        }
        .task(id: auth.user?.username) {
            if let u = auth.user {
                await streaks.recordOpen(username: u.username)
            } else {
                streaks.clear()
            }
        }
        .onChange(of: auth.justLoggedInUsername) { _, name in
            guard let name else { return }
            welcomeName = name
            welcomeAvatar = auth.user?.avatarURL
            withAnimation { showWelcome = true }
            Task {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                await MainActor.run {
                    withAnimation { showWelcome = false }
                    auth.justLoggedInUsername = nil
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, let u = auth.user {
                Task { await streaks.recordOpen(username: u.username) }
            }
            if phase == .active {
                Task { await auth.restoreSessionIfNeeded() }
            }
        }
        .onChange(of: network.isOnline) { _, online in
            if online {
                Task { await auth.restoreSessionIfNeeded() }
            }
        }
        .onOpenURL { url in
            pendingBackupURL = url
        }
        .confirmationDialog(
            "Restore this backup?",
            isPresented: Binding(
                get: { pendingBackupURL != nil },
                set: { if !$0 { pendingBackupURL = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Restore and overwrite", role: .destructive) {
                if let url = pendingBackupURL {
                    pendingBackupURL = nil
                    restoreBackup(from: url)
                }
            }
            Button("Cancel", role: .cancel) {
                pendingBackupURL = nil
            }
        } message: {
            Text("This replaces your current settings, saved accounts and drafts with the backup.")
        }
        .alert(backupAlertTitle, isPresented: $showBackupAlert) {
            Button("OK") {}
        } message: {
            Text(backupAlertMessage)
        }
    }

    private func restoreBackup(from url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            try BackupManager.restore(from: data)
            auth.reloadSavedAccounts()
            CustomFontStore.shared.reload()
            if let active = UserDefaults.standard.string(forKey: "activeUsername") {
                streaks.load(username: active, force: true)
            }
            backupAlertTitle = "Restored"
            backupAlertMessage = "Settings, accounts, drafts and fonts restored."
        } catch {
            backupAlertTitle = "Could not restore"
            backupAlertMessage = error.localizedDescription
        }
        showBackupAlert = true
    }
}
