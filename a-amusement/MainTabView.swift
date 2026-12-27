//
//  MainTabView.swift
//  a-amusement
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var auth: AuthStore
    @StateObject private var duoNav = DuoNav()
    @State private var tab: Tab = .feed
    @AppStorage("rememberLastTab") private var rememberLastTab = true

    enum Tab: String, Hashable {
        case feed, me
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { FeedView() }
                .tabItem { Label("Home", systemImage: "house") }
                .tag(Tab.feed)
            NavigationStack { MeView() }
                .tabItem { Label("Me", systemImage: "person") }
                .tag(Tab.me)
        }
        .environmentObject(duoNav)
        .onAppear {
            if rememberLastTab, let raw = UserDefaults.standard.string(forKey: "lastTab"), let t = Tab(rawValue: raw) {
                tab = t
            }
        }
        .onChange(of: tab) { _, value in
            UserDefaults.standard.set(value.rawValue, forKey: "lastTab")
        }
        .sheet(isPresented: $duoNav.showNotifications, onDismiss: { Task { await duoNav.refreshUnread(token: auth.token) } }) {
            NotificationsView().environmentObject(auth)
        }
        .task { await duoNav.refreshUnread(token: auth.token) }
        .onReceive(NotificationCenter.default.publisher(for: .notificationsChanged)) { _ in
            Task { await duoNav.refreshUnread(token: auth.token) }
        }
    }
}
