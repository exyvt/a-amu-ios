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
                if auth.hasAccess {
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
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, let u = auth.user {
                Task { await streaks.recordOpen(username: u.username) }
            }
        }
    }
}
