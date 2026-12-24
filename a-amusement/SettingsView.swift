//
//  SettingsView.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("appearance") private var appearance: AppAppearance = .system
    @AppStorage("backgroundStyle") private var backgroundStyle: AppBackgroundStyle = .gradient
    @AppStorage("gradientIntensity") private var gradientIntensity: Double = 0.7
    @AppStorage("accentR") private var accentR: Double = 0
    @AppStorage("accentG") private var accentG: Double = 0.478
    @AppStorage("accentB") private var accentB: Double = 1.0
    @AppStorage("showPostImages") private var showPostImages: Bool = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled: Bool = true
    @AppStorage("showRepostButton") private var showRepostButton: Bool = true
    @AppStorage("showStreakBar") private var showStreakBar: Bool = true
    @AppStorage("notifyPosts") private var notifyPosts: Bool = true
    @AppStorage("notifyLikes") private var notifyLikes: Bool = true
    @AppStorage("notifyReposts") private var notifyReposts: Bool = true
    @AppStorage("notifyComments") private var notifyComments: Bool = true
    @AppStorage("notifyMentions") private var notifyMentions: Bool = true
    @AppStorage("notifyFollows") private var notifyFollows: Bool = true
    @AppStorage("notificationPreview") private var notificationPreview: Bool = true
    @AppStorage("notificationSound") private var notificationSound: Bool = true
    @AppStorage("notificationBadge") private var notificationBadge: Bool = true
    @AppStorage("notifyReleases") private var notifyReleases: Bool = true
    @AppStorage("confirmLogout") private var confirmLogout: Bool = true
    @AppStorage("confirmDeletePost") private var confirmDeletePost: Bool = true
    @AppStorage("postCornerRadius") private var postCornerRadius: Double = 16
    @AppStorage("postFontScale") private var postFontScale: Double = 1.0
    @AppStorage("showAvatarsInFeed") private var showAvatarsInFeed: Bool = true
    @AppStorage("showRepostedBy") private var showRepostedBy: Bool = true
    @AppStorage("relativeDates") private var relativeDates: Bool = false
    @AppStorage("hideLikeCounts") private var hideLikeCounts: Bool = false
    @AppStorage("compactCards") private var compactCards: Bool = false
    @AppStorage("showJoinDate") private var showJoinDate: Bool = true
    @AppStorage("tabBarLabels") private var tabBarLabels: Bool = true
    @AppStorage("tabBarSwipe") private var tabBarSwipe: Bool = true
    @AppStorage("feedPageSize") private var feedPageSize: Int = 20
    @AppStorage("imageCornerRadius") private var imageCornerRadius: Double = 12
    @AppStorage("showShareButton") private var showShareButton: Bool = true
    @AppStorage("confirmDeleteComment") private var confirmDeleteComment: Bool = true
    @AppStorage("defaultSearchType") private var defaultSearchType: String = "all"
    @AppStorage("pollIntervalMinutes") private var pollInterval: Int = 1
    @AppStorage("postFont") private var postFont: FontChoice = .system
    @AppStorage("usernameFont") private var usernameFont: FontChoice = .system
    @AppStorage("commentFont") private var commentFont: FontChoice = .system
    @AppStorage("tabBarFont") private var tabBarFont: FontChoice = .system
    @AppStorage("usernameFontScale") private var usernameFontScale: Double = 1.0
    @AppStorage("commentFontScale") private var commentFontScale: Double = 1.0
    @AppStorage("tabBarFontScale") private var tabBarFontScale: Double = 1.0
    @AppStorage("postLineSpacing") private var postLineSpacing: Double = 2
    @AppStorage("showTimestamps") private var showTimestamps = true
    @AppStorage("showCommentCount") private var showCommentCount = true
    @AppStorage("showDisplayNameInPosts") private var showDisplayNameInPosts = true
    @AppStorage("rememberLastTab") private var rememberLastTab = true
    @AppStorage("animationsEnabled") private var animationsEnabled = true
    @AppStorage("likeAnimations") private var likeAnimations = true
    @AppStorage("repostAnimations") private var repostAnimations = true
    @AppStorage("commentAnimations") private var commentAnimations = true
    @AppStorage("postAnimations") private var postAnimations = true
    @AppStorage("animationSpeed") private var animationSpeed: Double = 1.0
    @AppStorage("imageMaxHeight") private var imageMaxHeight: Double = 260
    @AppStorage("showBio") private var showBio = true
    @AppStorage("searchLimit") private var searchLimit = 20
    @AppStorage("trendsLimit") private var trendsLimit = 20
    @AppStorage("notificationsPageSize") private var notificationsPageSize = 20
    @AppStorage("showTrendsInSearch") private var showTrendsInSearch = true
    @AppStorage("searchAutoFocus") private var searchAutoFocus = true
    @AppStorage("showProfileStats") private var showProfileStats = true
    @AppStorage("showShareOnCards") private var showShareOnCards = true
    @AppStorage("latestReleaseName") private var latestReleaseName: String = ""
    @AppStorage("latestReleaseTag") private var latestReleaseTag: String = ""
    @AppStorage("latestReleaseURL") private var latestReleaseURL: String = ""
    @State private var customColor: Color = .blue
    @State private var notifStatus: String = ""
    @State private var showAddAccount = false
    @State private var cacheCleared = false
    @State private var showResetConfirm = false
    @State private var showResetAllConfirm = false
    @State private var showLogoutConfirm = false
    @State private var releaseChecking = false
    @State private var releaseStatus = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                List {
                    accountSection
                    appearanceSection
                    animationsSection
                    fontsSection
                    feedSection
                    tabsSection
                    profileSection
                    searchSection
                    notificationsSection
                    updatesSection
                    accountsSection
                    dataSection
                    aboutSection
                    sessionSection
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAddAccount) {
                LoginView(showsGuestOption: false)
                    .environmentObject(auth)
            }
            .onChange(of: auth.user?.username) { _, name in
                if showAddAccount && name != nil { showAddAccount = false }
            }
            .onChange(of: auth.savedAccounts.count) { _, _ in
                if showAddAccount { showAddAccount = false }
            }
            .confirmationDialog("Reset appearance?", isPresented: $showResetConfirm, titleVisibility: .visible) {
                Button("Reset", role: .destructive) { resetAppearance() }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Reset all settings?", isPresented: $showResetAllConfirm, titleVisibility: .visible) {
                Button("Reset all", role: .destructive) { resetAllSettings() }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Log out?", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
                Button("Log out", role: .destructive) { auth.logout() }
                Button("Cancel", role: .cancel) {}
            }
            .onAppear {
                customColor = Color(red: accentR, green: accentG, blue: accentB)
            }
            .onChange(of: customColor) { _, new in
                if let c = UIColor(new).cgColor.components, c.count >= 3 {
                    accentR = Double(c[0])
                    accentG = Double(c[1])
                    accentB = Double(c[2])
                }
            }
        }
        .tint(theme.color)
    }

    // MARK: - Sections

    @ViewBuilder private var accountSection: some View {
        Section("Account") {
            if let u = auth.user {
                LabeledContent("Username", value: "@\(u.username)")
                if let e = u.email, !e.isEmpty {
                    LabeledContent("Email", value: e)
                }
                if let r = u.role, !r.isEmpty {
                    LabeledContent("Role", value: r)
                }
                if let c = u.created_at, !c.isEmpty {
                    LabeledContent("Joined", value: c.formattedDate)
                }
                if let p = u.posts {
                    LabeledContent("Posts", value: "\(p)")
                }
            } else if auth.isGuest {
                LabeledContent("Account", value: "Guest")
            }
        }
    }

    private var appearanceSection: some View {
        Section("Appearance") {
            VStack(alignment: .leading, spacing: 8) {
                Text("Accent color")
                    .font(.subheadline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(AppTheme.allCases) { t in
                            Button { theme = t } label: {
                                Group {
                                    if t == .custom {
                                        Circle()
                                            .fill(AngularGradient(
                                                gradient: Gradient(colors: [.red, .orange, .yellow, .green, .mint, .blue, .purple, .pink, .red]),
                                                center: .center
                                            ))
                                    } else {
                                        Circle().fill(t.color)
                                    }
                                }
                                .frame(width: 32, height: 32)
                                .overlay(
                                        Circle().stroke(
                                            theme == t ? Color.primary : Color.primary.opacity(0.15),
                                            lineWidth: theme == t ? 3 : 1
                                        )
                                    )
                                    .padding(3)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(t.displayName)
                        }
                    }
                }
                Text(theme.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if theme == .custom {
                ColorPicker("Custom accent color", selection: $customColor, supportsOpacity: false)
            }
            Picker("Appearance", selection: $appearance) {
                ForEach(AppAppearance.allCases) { a in
                    Text(a.displayName).tag(a)
                }
            }
            .pickerStyle(.segmented)
            Picker("Background", selection: $backgroundStyle) {
                ForEach(AppBackgroundStyle.allCases) { b in
                    Text(b.displayName).tag(b)
                }
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Background intensity")
                    Spacer()
                    Text("\(Int(gradientIntensity * 100))%").foregroundStyle(.secondary)
                }
                Slider(value: $gradientIntensity, in: 0...1)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Post card roundness")
                    Spacer()
                    Text("\(Int(postCornerRadius)) pt").foregroundStyle(.secondary)
                }
                Slider(value: $postCornerRadius, in: 8...28, step: 1)
            }
            Button {
                showResetConfirm = true
            } label: {
                Text("Reset appearance").frame(maxWidth: .infinity, alignment: .center)
            }
            Button(role: .destructive) {
                showResetAllConfirm = true
            } label: {
                Text("Reset all settings").frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private var animationsSection: some View {
        Section("Animations") {
            Toggle("Enable animations", isOn: $animationsEnabled)
            Group {
                Toggle("Like animation", isOn: $likeAnimations)
                Toggle("Repost animation", isOn: $repostAnimations)
                Toggle("Comment animation", isOn: $commentAnimations)
                Toggle("Post animation", isOn: $postAnimations)
                Picker("Animation speed", selection: $animationSpeed) {
                    Text("Fast").tag(0.6)
                    Text("Normal").tag(1.0)
                    Text("Slow").tag(1.5)
                }
            }
            .disabled(!animationsEnabled)
        }
    }

    private var fontsSection: some View {
        Section {
            Text("You can also add your own .ttf or .otf font files in any font picker.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            NavigationLink {
                FontPickerView(title: "Post text font", selection: $postFont)
            } label: {
                LabeledContent("Post text font", value: postFont.displayName)
            }
            scaleSlider("Post text size", value: $postFontScale, range: 0.85...1.4)
            NavigationLink {
                FontPickerView(title: "Username font", selection: $usernameFont)
            } label: {
                LabeledContent("Username font", value: usernameFont.displayName)
            }
            scaleSlider("Username size", value: $usernameFontScale, range: 0.85...1.4)
            NavigationLink {
                FontPickerView(title: "Comment font", selection: $commentFont)
            } label: {
                LabeledContent("Comment font", value: commentFont.displayName)
            }
            scaleSlider("Comment size", value: $commentFontScale, range: 0.85...1.4)
            NavigationLink {
                FontPickerView(title: "Tab bar label font", selection: $tabBarFont)
            } label: {
                LabeledContent("Tab bar label font", value: tabBarFont.displayName)
            }
            scaleSlider("Tab bar label size", value: $tabBarFontScale, range: 0.8...1.4)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Post line spacing")
                    Spacer()
                    Text("\(Int(postLineSpacing)) pt").foregroundStyle(.secondary)
                }
                Slider(value: $postLineSpacing, in: 0...12, step: 1)
            }
        } header: {
            Text("Fonts")
        }
    }

    private func scaleSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue * 100))%").foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 0.05)
        }
    }

    private var feedSection: some View {
        Section("Posts") {
            Toggle("Show images in posts", isOn: $showPostImages)
            Toggle("Show avatars in posts", isOn: $showAvatarsInFeed)
            Toggle("Show display names in posts", isOn: $showDisplayNameInPosts)
            Toggle("Show timestamps", isOn: $showTimestamps)
            Toggle("Show comment count", isOn: $showCommentCount)
            Toggle("Show repost button in posts", isOn: $showRepostButton)
            Toggle("Show who reposted", isOn: $showRepostedBy)
            Toggle("Hide like counts", isOn: $hideLikeCounts)
            Toggle("Compact post cards", isOn: $compactCards)
            Toggle("Relative dates", isOn: $relativeDates)
            Toggle("Show share button on posts", isOn: $showShareButton)
            Toggle("Show share button on cards", isOn: $showShareOnCards)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Image corner roundness")
                    Spacer()
                    Text("\(Int(imageCornerRadius)) pt").foregroundStyle(.secondary)
                }
                Slider(value: $imageCornerRadius, in: 0...24, step: 1)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Post image max height")
                    Spacer()
                    Text("\(Int(imageMaxHeight)) pt").foregroundStyle(.secondary)
                }
                Slider(value: $imageMaxHeight, in: 120...420, step: 20)
            }
            Picker("Posts per page", selection: $feedPageSize) {
                Text("10").tag(10)
                Text("20").tag(20)
                Text("30").tag(30)
                Text("50").tag(50)
            }
        }
    }

    private var tabsSection: some View {
        Section("Tab bar") {
            Toggle("Show tab labels", isOn: $tabBarLabels)
            Toggle("Slide on tab bar to switch tabs", isOn: $tabBarSwipe)
            Toggle("Remember last tab", isOn: $rememberLastTab)
        }
    }

    private var profileSection: some View {
        Section("Profile & feedback") {
            Toggle("Show bio", isOn: $showBio)
            Toggle("Show profile stats", isOn: $showProfileStats)
            Toggle("Show join dates", isOn: $showJoinDate)
            Toggle("Show streak bar on Me", isOn: $showStreakBar)
            Toggle("Haptic feedback", isOn: $hapticsEnabled)
            Toggle("Ask before deleting a post", isOn: $confirmDeletePost)
            Toggle("Ask before deleting a comment", isOn: $confirmDeleteComment)
        }
    }

    private var searchSection: some View {
        Section("Search") {
            Toggle("Show trends in search", isOn: $showTrendsInSearch)
            Toggle("Focus search field automatically", isOn: $searchAutoFocus)
            Picker("Default search type", selection: $defaultSearchType) {
                Text("All").tag("all")
                Text("Users").tag("users")
                Text("Posts").tag("posts")
            }
            .pickerStyle(.segmented)
            Picker("Results per search", selection: $searchLimit) {
                Text("10").tag(10)
                Text("20").tag(20)
                Text("30").tag(30)
                Text("50").tag(50)
            }
        }
    }

    private var notificationsSection: some View {
        Section("Notifications") {
            Button {
                Task {
                    let granted = await NotificationService.requestPermission()
                    notifStatus = granted ? "Enabled" : "Disabled"
                }
            } label: {
                Text("Request notification permission").frame(maxWidth: .infinity, alignment: .center)
            }
            if !notifStatus.isEmpty {
                Text(notifStatus).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center)
            }
            Toggle("Notify me about activity on my posts", isOn: $notifyPosts)
            Group {
                Toggle("Likes", isOn: $notifyLikes)
                Toggle("Reposts", isOn: $notifyReposts)
                Toggle("Comments and replies", isOn: $notifyComments)
                Toggle("Mentions", isOn: $notifyMentions)
                Toggle("New followers", isOn: $notifyFollows)
            }
            .disabled(!notifyPosts)
            Picker("Check for activity every", selection: $pollInterval) {
                Text("1 min").tag(1)
                Text("2 min").tag(2)
                Text("5 min").tag(5)
                Text("15 min").tag(15)
            }
            .disabled(!notifyPosts)
            Picker("Notifications per page", selection: $notificationsPageSize) {
                Text("20").tag(20)
                Text("30").tag(30)
                Text("50").tag(50)
            }
            Group {
                Toggle("Show post text in notifications", isOn: $notificationPreview)
                Toggle("Play a sound", isOn: $notificationSound)
                Toggle("Show app badge", isOn: $notificationBadge)
            }
            Toggle("Notify me about GitHub releases", isOn: $notifyReleases)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("Open system settings").frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private var updatesSection: some View {
        Section("Updates") {
            if !latestReleaseName.isEmpty {
                LabeledContent("Latest release", value: latestReleaseTag.isEmpty ? latestReleaseName : "\(latestReleaseName) (\(latestReleaseTag))")
            }
            if let url = URL(string: latestReleaseURL), !latestReleaseURL.isEmpty {
                Link("View release on GitHub", destination: url)
            }
            Button {
                releaseStatus = ""
                releaseChecking = true
                Task {
                    let rel = await ReleaseChecker.fetchLatest()
                    await MainActor.run {
                        if let rel {
                            ReleaseChecker.store(rel)
                            releaseStatus = "Latest is \(rel.tag_name) (installed \(ReleaseChecker.currentVersion))"
                        } else {
                            releaseStatus = "Could not check for a release."
                        }
                        releaseChecking = false
                    }
                }
            } label: {
                Text(releaseChecking ? "Checking…" : "Check for new release now").frame(maxWidth: .infinity, alignment: .center)
            }
            .disabled(releaseChecking)
            if !releaseStatus.isEmpty {
                Text(releaseStatus).font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .center)
            }
            Link("GitHub repository", destination: URL(string: "https://github.com/\(ReleaseChecker.repo)")!)
        }
    }

    private var accountsSection: some View {
        Section("Accounts") {
            if auth.savedAccounts.isEmpty {
                Text(auth.isGuest ? "You are browsing as a guest." : "No saved accounts.")
                    .foregroundStyle(.secondary)
            }
            ForEach(auth.savedAccounts) { acc in
                HStack {
                    Text("@\(acc.username)")
                    Spacer()
                    if auth.user?.username == acc.username {
                        Text("Active").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Button("Switch") { auth.switchAccount(to: acc.username) }
                    }
                    Button(role: .destructive) {
                        auth.removeAccount(username: acc.username)
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            if auth.isGuest {
                Button {
                    dismiss()
                    auth.exitGuestMode()
                } label: {
                    Text("Log in or sign up").frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                Button {
                    showAddAccount = true
                } label: {
                    Text("Add account").frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
    }

    private var dataSection: some View {
        Section("Data & storage") {
            Button {
                URLCache.shared.removeAllCachedResponses()
                cacheCleared = true
            } label: {
                Text(cacheCleared ? "Image cache cleared" : "Clear image cache").frame(maxWidth: .infinity, alignment: .center)
            }
            Button {
                Task { await auth.refreshUser() }
            } label: {
                Text("Reload profile").frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: appVersion)
            Link("API docs", destination: URL(string: "https://app.a-amu.uk/api-docs")!)
            Link("Website", destination: URL(string: "https://app.a-amu.uk")!)
        }
    }

    @ViewBuilder private var sessionSection: some View {
        Section("Session") {
            Toggle("Ask before logging out", isOn: $confirmLogout)
            if auth.isGuest {
                Button(role: .destructive) {
                    auth.exitGuestMode()
                } label: {
                    Text("Exit guest mode").frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                Button(role: .destructive) {
                    if confirmLogout {
                        showLogoutConfirm = true
                    } else {
                        auth.logout()
                    }
                } label: {
                    Text("Log out").frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
    }

    // MARK: - Helpers

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    private func resetAppearance() {
        theme = .blue
        appearance = .system
        backgroundStyle = .gradient
        gradientIntensity = 0.7
        accentR = 0
        accentG = 0.478
        accentB = 1.0
        customColor = .blue
    }

    private func resetAllSettings() {
        resetAppearance()
        showPostImages = true
        hapticsEnabled = true
        showRepostButton = true
        showStreakBar = true
        postCornerRadius = 16
        postFontScale = 1.0
        notifyPosts = true
        notifyLikes = true
        notifyReposts = true
        notifyComments = true
        notifyMentions = true
        notifyFollows = true
        notificationPreview = true
        notificationSound = true
        notificationBadge = true
        notifyReleases = true
        confirmLogout = true
        confirmDeletePost = true
        showAvatarsInFeed = true
        showRepostedBy = true
        relativeDates = false
        hideLikeCounts = false
        compactCards = false
        showJoinDate = true
        tabBarLabels = true
        tabBarSwipe = true
        feedPageSize = 20
        imageCornerRadius = 12
        showShareButton = true
        confirmDeleteComment = true
        defaultSearchType = "all"
        pollInterval = 1
        postFont = .system
        usernameFont = .system
        commentFont = .system
        tabBarFont = .system
        usernameFontScale = 1.0
        commentFontScale = 1.0
        tabBarFontScale = 1.0
        postLineSpacing = 2
        showTimestamps = true
        showCommentCount = true
        showDisplayNameInPosts = true
        rememberLastTab = true
        animationsEnabled = true
        likeAnimations = true
        repostAnimations = true
        commentAnimations = true
        postAnimations = true
        animationSpeed = 1.0
        imageMaxHeight = 260
        showBio = true
        searchLimit = 20
        trendsLimit = 20
        notificationsPageSize = 20
        showTrendsInSearch = true
        searchAutoFocus = true
        showProfileStats = true
        showShareOnCards = true
    }
}
