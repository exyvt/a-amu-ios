//
//  MainTabView.swift
//  a-amusement
//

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
    @State private var isDuo = false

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
        GeometryReader { outer in
            let duo = DeviceLayout.isDuo(size: outer.size, insets: outer.safeAreaInsets)
            ZStack(alignment: duo ? .trailing : .bottom) {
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
                .environmentObject(duoNav)

                if duo {
                    verticalTabBar
                        .padding(.trailing, 8)
                        .padding(.vertical)
                } else {
                    horizontalTabBar
                        .readableWidth(620)
                }
            }
            .onAppear { isDuo = duo; duoNav.isDuo = duo }
            .onChange(of: duo) { _, v in isDuo = v; duoNav.isDuo = v }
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
        .sheet(isPresented: $duoNav.showNotifications) {
            NotificationsView().environmentObject(auth)
        }
        .navigationDestination(isPresented: $duoNav.showSearch) {
            SearchView()
        }
        .task { await duoNav.refreshUnread(token: auth.token) }
        .onReceive(NotificationCenter.default.publisher(for: .notificationsChanged)) { _ in
            Task { await duoNav.refreshUnread(token: auth.token) }
        }
    }

    // MARK: - Horizontal tab bar (non-Duo)

    private var horizontalTabBar: some View {
        let spacing: CGFloat = 4
        let slotH: CGFloat = 56
        return GeometryReader { proxy in
            let width = proxy.size.width
            let slotW = max(0, (width - spacing * 2) / 3)
            ZStack(alignment: .leading) {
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
        .onAppear {
            if rememberLastTab, let raw = UserDefaults.standard.string(forKey: "lastTab"), let t = Tab(rawValue: raw) {
                tab = t
            }
        }
        .onDisappear {
            longPressTask?.cancel()
        }
    }

    // MARK: - Vertical tab bar (Duo)

    private var verticalTabBar: some View {
        let spacing: CGFloat = 4
        let itemH: CGFloat = 48
        let slotCount: CGFloat = 5
        let totalH = itemH * slotCount + spacing * (slotCount - 1)
        let selectedVisualIndex: CGFloat = tab == .me ? 4 : 3
        return GeometryReader { proxy in
            let height = proxy.size.height
            ZStack(alignment: .top) {
                // sliding pill
                Capsule(style: .continuous)
                    .fill(.clear)
                    .frame(width: itemH - 8, height: itemH - 8)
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
                    .shadow(color: theme.color.opacity(0.35), radius: 10, y: 3)
                    .offset(y: selectedVisualIndex * (itemH + spacing) + 4)
                    .animation(.snappy(duration: 0.24), value: tab)
                    .allowsHitTesting(false)

                VStack(spacing: spacing) {
                    // bell
                    verticalItem(systemImage: duoNav.unread > 0 ? "bell.badge.fill" : "bell", label: nil) {
                        duoNav.showNotifications = true
                    }
                    .overlay(alignment: .topTrailing) {
                        if duoNav.unread > 0 {
                            Text(duoNav.unread > 99 ? "99+" : "\(duoNav.unread)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(.red))
                                .offset(x: 6, y: -6)
                        }
                    }
                    // search
                    verticalItem(systemImage: "magnifyingglass", label: nil) {
                        duoNav.showSearch = true
                    }
                    // plus
                    verticalItem(systemImage: "plus", label: nil) {
                        openNewPost()
                    }
                    // home
                    verticalItem(systemImage: tab == .feed ? (feedTabIcon == "house" ? "house.fill" : feedTabIcon) : (feedTabIcon == "house" ? "house" : feedTabIcon), label: nil) {
                        selectTab(.feed)
                    }
                    // me (avatar)
                    Button {
                        if !didLongPress { selectTab(.me) }
                    } label: {
                        avatarView
                            .frame(width: itemH, height: itemH)
                    }
                    .buttonStyle(.plain)
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                            if haptics { Haptics.impact(.medium) }
                            didLongPress = true
                            showSwitcher = true
                        }
                    )
                }
                .frame(width: itemH, height: totalH)
            }
            .frame(width: itemH, height: totalH)
            .contentShape(Rectangle())
            .gesture(verticalBarGesture(itemH: itemH, spacing: spacing))
        }
        .frame(width: itemH + 8)
        .padding(.vertical, 6)
        .padding(.horizontal, 4)
        .glassEffect(.clear, in: .rect(cornerRadius: 28, style: .continuous))
        .onAppear {
            if rememberLastTab, let raw = UserDefaults.standard.string(forKey: "lastTab"), let t = Tab(rawValue: raw) {
                tab = t
            }
        }
        .onDisappear {
            longPressTask?.cancel()
        }
    }

    private func verticalItem(systemImage: String, label: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(theme.color)
                .frame(width: 48, height: 48)
        }
        .buttonStyle(.plain)
    }

    private var avatarView: some View {
        Group {
            if let url = auth.user?.avatarURL {
                AsyncImage(url: url) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Circle().fill(.gray.opacity(0.3))
                }
                .frame(width: 32, height: 32)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(theme.color.opacity(0.2))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text(String((auth.user?.username ?? "?").prefix(1)).uppercased())
                            .font(.headline)
                            .foregroundStyle(theme.color)
                    )
            }
        }
    }

    private func verticalBarGesture(itemH: CGFloat, spacing: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                guard !didLongPress else { return }
                let slot = verticalSlotIndex(atY: value.location.y, itemH: itemH, spacing: spacing)
                if pressingSlot == nil {
                    pressingSlot = slot
                    pressStart = value.startLocation
                    if slot == 4 {
                        longPressTask?.cancel()
                        longPressTask = Task {
                            try? await Task.sleep(nanoseconds: 450_000_000)
                            guard !Task.isCancelled else { return }
                            await MainActor.run {
                                guard pressingSlot == 4, !didLongPress else { return }
                                didLongPress = true
                                if haptics { Haptics.impact(.medium) }
                                showSwitcher = true
                            }
                        }
                    }
                    if tabBarSwipe {
                        previewVerticalSlot(slot)
                    }
                } else {
                    let dy = value.location.y - pressStart.y
                    if hypot(value.location.x - pressStart.x, dy) > 18 {
                        longPressTask?.cancel()
                        longPressTask = nil
                    }
                    if tabBarSwipe {
                        previewVerticalSlot(slot)
                    }
                }
            }
            .onEnded { value in
                longPressTask?.cancel()
                longPressTask = nil
                let slot = verticalSlotIndex(atY: value.location.y, itemH: itemH, spacing: spacing)
                if !didLongPress {
                    selectVerticalSlot(slot)
                }
                pressingSlot = nil
                didLongPress = false
            }
    }

    private func verticalSlotIndex(atY y: CGFloat, itemH: CGFloat, spacing: CGFloat) -> Int {
        guard itemH > 0 else { return 0 }
        let i = Int(floor(y / (itemH + spacing)))
        return max(0, min(4, i))
    }

    private func previewVerticalSlot(_ slot: Int) {
        // visual feedback only; selection happens on end
    }

    private func selectVerticalSlot(_ slot: Int) {
        switch slot {
        case 0: duoNav.showNotifications = true
        case 1: duoNav.showSearch = true
        case 2: openNewPost()
        case 3: selectTab(.feed)
        case 4: if !didLongPress { selectTab(.me) }
        default: break
        }
    }

    // MARK: - Shared

    private func selectTab(_ t: Tab) {
        tab = t
        UserDefaults.standard.set(t.rawValue, forKey: "lastTab")
    }

    private func openNewPost() {
        guard auth.isLoggedIn else {
            auth.promptLogin("Log in to create posts.")
            return
        }
        showNewPost = true
    }

    private func tabItem(_ t: Tab, icon: String, label: String) -> some View {
        Button {
            if !didLongPress { selectTab(t) }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                if tabBarLabels {
                    Text(label)
                        .font(tabBarFont.font(size: 10 * tabFontScale, weight: .medium))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(tab == t ? theme.color : .secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var plusItem: some View {
        Button { openNewPost() } label: {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(theme.color)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var meItem: some View {
        Button {
            if !didLongPress { selectTab(.me) }
        } label: {
            avatarView2
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                if haptics { Haptics.impact(.medium) }
                didLongPress = true
                showSwitcher = true
            }
        )
    }

    private var avatarView2: some View {
        Group {
            if let url = auth.user?.avatarURL {
                AsyncImage(url: url) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    Circle().fill(.gray.opacity(0.3))
                }
                .frame(width: 28, height: 28)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(theme.color.opacity(0.2))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Text(String((auth.user?.username ?? "?").prefix(1)).uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.color)
                    )
            }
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

    private func previewSlot(_ slot: Int) {
        // visual feedback only
    }

    private func selectSlot(_ slot: Int) {
        switch slot {
        case 0: selectTab(.feed)
        case 1: openNewPost()
        case 2: selectTab(.me)
        default: break
        }
    }
}
