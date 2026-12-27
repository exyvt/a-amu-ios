//
//  MainTabView.swift
//  a-amusement
//

import Combine
import SwiftUI
import UIKit

struct MainTabView: View {
    @EnvironmentObject var auth: AuthStore
    @StateObject private var duoNav = DuoNav()
    @State private var showNewPost = false
    @State private var showSwitcher = false
    @State private var tab: Tab = .feed
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("hapticsEnabled") private var haptics = true
    @AppStorage("tabBarLabels") private var tabBarLabels = true
    @AppStorage("tabBarSwipe") private var tabBarSwipe = true
    @AppStorage("feedTabIcon") private var feedTabIcon: String = "house"
    @AppStorage("feedTabLabel") private var feedTabLabel: String = "Home"
    @AppStorage("tabBarFont") private var tabBarFont: FontChoice = .system
    @AppStorage("tabBarFontScale") private var tabFontScale: Double = 1.0
    @AppStorage("rememberLastTab") private var rememberLastTab = true
    @State private var pressingSlot: Int? = nil
    @State private var pressStart: CGPoint = .zero
    @State private var longPressTask: Task<Void, Never>? = nil
    @State private var didLongPress = false

    enum Tab: String {
        case feed, me

        var slot: Int {
            switch self {
            case .feed: return 0
            case .me: return 2
            }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let duo = DeviceLayout.isDuo(size: proxy.size, insets: proxy.safeAreaInsets)
            // On iPhone Duo the camera and status bar live in an occlusion region
            // (an 84 x ~174 strip on the trailing edge). The rail must sit below
            // that strip, not inside it, so read the region instead of guessing.
            let frames: (strip: CGRect?, camera: CGRect?) = {
                if #available(iOS 27.1, *), duo {
                    return duoOcclusionFrames(proxy: proxy)
                }
                return (nil, nil)
            }()
            let railTop: CGFloat = frames.strip.map { $0.maxY + 4 } ?? 174
            // Align the rail to the actual camera hole (399.7 pt) so it does not
            // extend to the left of the camera.
            let railTrailing: CGFloat = 466 - (399.7 + 48)
            ZStack {
                AccentGradientBackground()

                Group {
                    switch tab {
                    case .feed:
                        NavigationStack { FeedView() }
                    case .me:
                        NavigationStack { MeView() }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.trailing, duo ? 68 : 0)

                if duo {
                    duoRail
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(.top, railTop)
                        .padding(.trailing, railTrailing)
                } else {
                    tabBar
                        .readableWidth(620)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
            }
            .environmentObject(duoNav)
            .onAppear {
                duoNav.isDuo = duo
                if rememberLastTab, let raw = UserDefaults.standard.string(forKey: "lastTab"), let t = Tab(rawValue: raw) {
                    tab = t
                }
            }
            .onChange(of: duo) { _, value in
                duoNav.isDuo = value
            }
        }
        .fullScreenCover(isPresented: $showNewPost) {
            NewPostView()
                .environmentObject(auth)
        }
        .sheet(isPresented: $showSwitcher) {
            AccountSwitcherView()
                .environmentObject(auth)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $duoNav.showNotifications, onDismiss: { Task { await duoNav.refreshUnread(token: auth.token) } }) {
            NotificationsView()
                .environmentObject(auth)
        }
        .task { await duoNav.refreshUnread(token: auth.token) }
        .onReceive(NotificationCenter.default.publisher(for: .notificationsChanged)) { _ in
            Task { await duoNav.refreshUnread(token: auth.token) }
        }
    }

    private func openNewPost() {
        guard auth.isLoggedIn else {
            auth.promptLogin("Log in to create posts.")
            return
        }
        showNewPost = true
    }

    // MARK: - Tab bar

    private var tabBar: some View {
        let spacing: CGFloat = 4
        let slotH: CGFloat = 56
        return GeometryReader { proxy in
            let width = proxy.size.width
            let slotW = max(0, (width - spacing * 2) / 3)
            ZStack(alignment: .leading) {
                // sliding liquid glass pill behind the selected tab
                Capsule(style: .continuous)
                    .fill(.clear)
                    .frame(width: slotW, height: slotH - 8)
                    .glassEffect(.regular.tint(theme.color.opacity(0.38)).interactive(), in: .capsule)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.85),
                                        Color.white.opacity(0.18),
                                        theme.color.opacity(0.45)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    )
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(Color.white.opacity(0.45))
                            .frame(width: slotW * 0.42, height: 1.5)
                            .blur(radius: 0.6)
                            .padding(.top, 4)
                    }
                    .shadow(color: theme.color.opacity(0.35), radius: 10, y: 3)
                    .offset(x: CGFloat(tab.slot) * (slotW + spacing))
                    .animation(.snappy(duration: 0.24), value: tab)
                    .allowsHitTesting(false)

                HStack(spacing: spacing) {
                    tabItem(.feed, icon: tab == .feed ? (feedTabIcon == "house" ? "house.fill" : feedTabIcon) : (feedTabIcon == "house" ? "house" : feedTabIcon), label: feedTabLabel)
                    plusItem
                    meItem
                }
                .frame(width: width, height: slotH)
            }
            .frame(width: width, height: slotH)
            .contentShape(Rectangle())
            .gesture(barGesture(slotW: slotW, spacing: spacing))
        }
        .frame(height: slotH)
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .glassEffect(.clear, in: .rect(cornerRadius: 36, style: .continuous))
        .padding(.horizontal)
        .padding(.bottom, 8)
        .onDisappear {
            longPressTask?.cancel()
        }
    }

    // MARK: - Duo side rail

    private var duoRail: some View {
        VStack(spacing: 2) {
            duoIconButton(icon: "magnifyingglass", label: "Search and trends") {
                openSearch()
            }
            duoIconButton(icon: duoNav.unread > 0 ? "bell.badge.fill" : "bell", label: "Notifications", badge: duoNav.unread) {
                duoNav.showNotifications = true
            }
            Rectangle()
                .fill(.secondary.opacity(0.25))
                .frame(width: 24, height: 1)
                .padding(.vertical, 4)
            duoFeedItem
            duoPlusItem
            duoMeItem
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 2)
        .glassEffect(.clear, in: .rect(cornerRadius: 28, style: .continuous))
    }

    private func duoIconButton(icon: String, label: String, badge: Int = 0, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(theme.color)
                    .frame(width: 44, height: 44)
                if badge > 0 {
                    Text(badge > 99 ? "99+" : "\(badge)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(.red))
                        .offset(x: 0, y: 2)
                }
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var duoFeedItem: some View {
        let icon = feedTabIcon == "house" ? (tab == .feed ? "house.fill" : "house") : feedTabIcon
        return Button { selectTab(.feed) } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(height: 24)
                if tabBarLabels {
                    Text(feedTabLabel)
                        .font(tabBarFont.font(size: 9 * tabFontScale, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(width: 44, height: 44)
            .foregroundStyle(tab == .feed ? theme.color : Color.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(feedTabLabel)
        .accessibilityAddTraits(.isButton)
    }

    private var duoPlusItem: some View {
        Button { openNewPost() } label: {
            Image(systemName: "plus")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(theme.color))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New post")
    }

    private var duoMeItem: some View {
        Button { selectTab(.me) } label: {
            VStack(spacing: 2) {
                Group {
                    if let u = auth.user {
                        AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.3)) }
                            .frame(width: 24, height: 24).clipShape(Circle())
                    } else {
                        Image(systemName: "person")
                            .font(.system(size: 20, weight: .semibold))
                            .frame(height: 24)
                    }
                }
                .frame(height: 24)
                if tabBarLabels {
                    Text("Me")
                        .font(tabBarFont.font(size: 9 * tabFontScale, weight: .medium))
                        .lineLimit(1)
                }
            }
            .frame(width: 44, height: 44)
            .foregroundStyle(tab == .me ? theme.color : Color.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Me")
        .accessibilityHint("Long press to switch account")
        .onLongPressGesture {
            if haptics { Haptics.impact(.medium) }
            showSwitcher = true
        }
    }

    @available(iOS 27.1, *)
    private func duoOcclusionFrames(proxy: GeometryProxy) -> (strip: CGRect?, camera: CGRect?) {
        let regions = proxy.reservedRegions(kind: .occlusion)
        let strip = regions.max(by: {
            $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height
        })?.frame
        let camera = regions.min(by: {
            $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height
        })?.frame
        return (strip, camera)
    }

    private func openSearch() {
        if tab != .feed {
            selectTab(.feed)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                duoNav.showSearch = true
            }
        } else {
            duoNav.showSearch = true
        }
    }

    private func barGesture(slotW: CGFloat, spacing: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                guard !didLongPress else { return }
                let slot = slotIndex(atX: value.location.x, slotW: slotW, spacing: spacing)
                if pressingSlot == nil {
                    pressingSlot = slot
                    pressStart = value.startLocation
                    if slot == 2 {
                        longPressTask?.cancel()
                        longPressTask = Task {
                            try? await Task.sleep(nanoseconds: 450_000_000)
                            guard !Task.isCancelled else { return }
                            await MainActor.run {
                                guard pressingSlot == 2, !didLongPress else { return }
                                didLongPress = true
                                if haptics { Haptics.impact(.medium) }
                                showSwitcher = true
                            }
                        }
                    }
                    if tabBarSwipe {
                        previewSlot(slot)
                    }
                } else {
                    let dx = value.location.x - pressStart.x
                    let dy = value.location.y - pressStart.y
                    if hypot(dx, dy) > 18 {
                        longPressTask?.cancel()
                        longPressTask = nil
                    }
                    if tabBarSwipe {
                        previewSlot(slot)
                    }
                }
            }
            .onEnded { value in
                longPressTask?.cancel()
                longPressTask = nil
                let slot = slotIndex(atX: value.location.x, slotW: slotW, spacing: spacing)
                if !didLongPress {
                    selectSlot(slot)
                }
                pressingSlot = nil
                didLongPress = false
            }
    }

    private func slotIndex(atX x: CGFloat, slotW: CGFloat, spacing: CGFloat) -> Int {
        guard slotW > 0 else { return 0 }
        let i = Int(floor(x / (slotW + spacing)))
        return max(0, min(2, i))
    }

    private func selectSlot(_ slot: Int) {
        switch slot {
        case 0: selectTab(.feed)
        case 1: openNewPost()
        case 2: selectTab(.me)
        default: break
        }
    }

    private func previewSlot(_ slot: Int) {
        guard slot != 1 else { return }
        selectSlot(slot)
    }

    private func selectTab(_ t: Tab) {
        guard tab != t else { return }
        if haptics { Haptics.impact(.light) }
        if rememberLastTab { UserDefaults.standard.set(t.rawValue, forKey: "lastTab") }
        withAnimation(.snappy(duration: 0.2)) { tab = t }
    }

    private func tabItem(_ t: Tab, icon: String, label: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(height: 26)
            if tabBarLabels {
                Text(label)
                    .font(tabBarFont.font(size: 11 * tabFontScale, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .foregroundStyle(tab == t ? theme.color : Color.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    private var plusItem: some View {
        VStack {
            Image(systemName: "plus")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(theme.color))
                .glassEffect(.clear, in: .circle)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .accessibilityLabel("New post")
    }

    private var meItem: some View {
        VStack(spacing: 2) {
            Group {
                if let u = auth.user {
                    AsyncImage(url: u.avatarURL) { img in img.resizable().scaledToFill() } placeholder: { Circle().fill(.gray.opacity(0.3)) }
                        .frame(width: 26, height: 26).clipShape(Circle())
                } else {
                    Image(systemName: "person")
                        .font(.system(size: 20, weight: .semibold))
                        .frame(height: 26)
                }
            }
            .frame(height: 26)
            if tabBarLabels {
                Text("Me")
                    .font(tabBarFont.font(size: 11 * tabFontScale, weight: .medium))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .foregroundStyle(tab == .me ? theme.color : Color.secondary)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Me")
        .accessibilityHint("Long press to switch account")
    }
}

struct AccountSwitcherView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                ScrollView {
                    VStack(spacing: 12) {
                        if auth.savedAccounts.isEmpty {
                            Text(auth.isGuest ? "You are browsing as a guest." : "No saved accounts.")
                                .foregroundStyle(.secondary)
                                .padding(.top, 24)
                        }
                        ForEach(auth.savedAccounts) { acc in
                            Button {
                                auth.switchAccount(to: acc.username)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    if let url = acc.avatarURL {
                                        AsyncImage(url: url) { img in
                                            img.resizable().scaledToFill()
                                        } placeholder: {
                                            avatarFallback(acc)
                                        }
                                        .frame(width: 44, height: 44)
                                        .clipShape(Circle())
                                    } else {
                                        avatarFallback(acc)
                                    }
                                    Text("@\(acc.username)")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if auth.user?.username == acc.username {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(theme.color)
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .glassEffect(.clear, in: .rect(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            if auth.isGuest {
                                dismiss()
                                auth.exitGuestMode()
                            } else {
                                showAdd = true
                            }
                        } label: {
                            Label(auth.isGuest ? "Log in or sign up" : "Add account", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(theme.color)
                        .padding(.top, 4)
                    }
                    .padding()
                }
            }
            .navigationTitle("Switch account")
            .navigationBarTitleDisplayMode(.inline)
            .task { await auth.refreshAvatars() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                LoginView(showsGuestOption: false)
                    .environmentObject(auth)
            }
            .onChange(of: auth.user?.username) { _, name in
                guard name != nil else { return }
                if showAdd {
                    showAdd = false
                    Task {
                        try? await Task.sleep(nanoseconds: 250_000_000)
                        dismiss()
                    }
                }
            }
        }
        .tint(theme.color)
    }

    private func avatarFallback(_ acc: SavedAccount) -> some View {
        Circle()
            .fill(theme.color.opacity(0.2))
            .frame(width: 44, height: 44)
            .overlay(
                Text(String(acc.username.prefix(1)).uppercased())
                    .font(.headline)
                    .foregroundStyle(theme.color)
            )
    }
}
