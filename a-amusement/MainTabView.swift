//
//  MainTabView.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct MainTabView: View {
    @EnvironmentObject var auth: AuthStore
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
        ZStack(alignment: .bottom) {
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

            tabBar
                .readableWidth(620)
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
        .onAppear {
            if rememberLastTab, let raw = UserDefaults.standard.string(forKey: "lastTab"), let t = Tab(rawValue: raw) {
                tab = t
            }
        }
        .onDisappear {
            longPressTask?.cancel()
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
