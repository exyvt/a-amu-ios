//
//  SettingsView.swift
//  a-amusement
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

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
    @AppStorage("showLinkPreviews") private var showLinkPreviews: Bool = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled: Bool = true
    @AppStorage("hapticStrength") private var hapticStrength: Double = 1.0
    @AppStorage("feedTabIcon") private var feedTabIcon: String = "house"
    @AppStorage("feedTabLabel") private var feedTabLabel: String = "Home"
    @AppStorage("listenBrainzToken") private var listenBrainzToken: String = ""
    @AppStorage("postSignature") private var postSignature: String = ""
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
    @AppStorage("uiFont") private var uiFont: FontChoice = .system
    @AppStorage("uiFontScale") private var uiFontScale: Double = 1.0
    @AppStorage("titleFont") private var titleFont: FontChoice = .system
    @AppStorage("titleFontScale") private var titleFontScale: Double = 1.0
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
    @State private var revealEmail = false
    @State private var showBackupSheet = false
    @State private var backupPassphrase = ""
    @State private var backupPassphraseConfirm = ""
    @State private var backupError = ""
    @State private var backupShareURL: URL?
    @State private var showBackupShare = false
    @State private var showRestorePicker = false
    @State private var restoreURL: URL?
    @State private var showRestoreSheet = false
    @State private var restorePassphrase = ""
    @State private var restoreError = ""
    @State private var restoreSuccess = false
    @State private var showIconPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                List {
                    accountSection
                    appearanceSection
                    animationsSection
                    fontsSection
                    interfaceSection
                    musicSection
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
            .fileImporter(isPresented: $showRestorePicker, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let url = urls.first {
                    restoreURL = url
                    showRestoreSheet = true
                }
            }
            .sheet(isPresented: $showBackupSheet) { backupSheet }
            .sheet(isPresented: $showBackupShare) {
                if let url = backupShareURL {
                    ActivityView(items: [url])
                }
            }
            .sheet(isPresented: $showRestoreSheet) { restoreSheet }
            .sheet(isPresented: $showIconPicker) {
                IconPickerView(selection: $feedTabIcon)
            }
            .alert("Restored", isPresented: $restoreSuccess) {
                Button("OK") {}
            } message: {
                Text("Settings restored. Restart the app to apply all changes.")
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
                    if revealEmail {
                        LabeledContent("Email", value: e)
                    } else {
                        Button("Tap to reveal email") { revealEmail = true }
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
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

    private var interfaceSection: some View {
        Section("Interface") {
            NavigationLink {
                FontPickerView(title: "UI font", selection: $uiFont)
            } label: {
                LabeledContent("UI font", value: uiFont.displayName)
            }
            scaleSlider("UI font size", value: $uiFontScale, range: 0.85...1.4)
            NavigationLink {
                FontPickerView(title: "Top title font", selection: $titleFont)
            } label: {
                LabeledContent("Top title font", value: titleFont.displayName)
            }
            scaleSlider("Top title size", value: $titleFontScale, range: 0.85...1.4)
            Toggle("Show tab bar text", isOn: $tabBarLabels)
            HStack {
                Text("Feed button icon")
                Spacer()
                Button {
                    showIconPicker = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: feedTabIcon)
                        Text(feedTabIcon)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .glassEffect(.clear, in: .rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
            TextField("Feed button name (shown under the icon)", text: $feedTabLabel)
                .autocorrectionDisabled()
        }
    }

    private var musicSection: some View {
        Section("Music") {
            SecureField("ListenBrainz token", text: $listenBrainzToken)
                .textContentType(.password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Text("Spotify links are chosen per post from the new post screen.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("Add a ListenBrainz token to attach your currently playing song to a new post.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var feedSection: some View {
        Section("Posts") {
            Toggle("Show images in posts", isOn: $showPostImages)
            Toggle("Show link previews in posts", isOn: $showLinkPreviews)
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
            TextField("Custom signature added to posts", text: $postSignature, axis: .vertical)
                .lineLimit(2...4)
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
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Haptic strength")
                    Spacer()
                    Text("\(Int(hapticStrength * 100))%").foregroundStyle(.secondary)
                }
                Slider(value: $hapticStrength, in: 0.2...1.0, step: 0.1)
            }
            .disabled(!hapticsEnabled)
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
            Button {
                createBackup()
            } label: {
                Text("Back up settings").frame(maxWidth: .infinity, alignment: .center)
            }
            Button {
                showRestorePicker = true
            } label: {
                Text("Restore from backup").frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    private var backupSheet: some View {
        NavigationStack {
            Form {
                SecureField("Passphrase", text: $backupPassphrase)
                SecureField("Confirm passphrase", text: $backupPassphraseConfirm)
                if !backupError.isEmpty {
                    Text(backupError).foregroundStyle(.red)
                }
                Button("Create backup") { createBackup() }
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .navigationTitle("Back up settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showBackupSheet = false
                        backupPassphrase = ""
                        backupPassphraseConfirm = ""
                        backupError = ""
                    }
                }
            }
        }
    }

    private var restoreSheet: some View {
        NavigationStack {
            Form {
                SecureField("Passphrase", text: $restorePassphrase)
                if !restoreError.isEmpty {
                    Text(restoreError).foregroundStyle(.red)
                }
                Button("Restore") { performRestore() }
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .navigationTitle("Restore backup")
            .onAppear {
                if restorePassphrase.isEmpty {
                    restorePassphrase = BackupPassphraseStore.load() ?? ""
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showRestoreSheet = false
                        restorePassphrase = ""
                        restoreError = ""
                    }
                }
            }
        }
    }

    private func createBackup() {
        let passphrase = BackupPassphraseStore.generate()
        BackupPassphraseStore.save(passphrase)
        do {
            let data = try BackupManager.makeBackup(passphrase: passphrase)
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("a-amusement-backup.aamubackup")
            try data.write(to: url)
            backupShareURL = url
            showBackupSheet = false
            showBackupShare = true
            backupPassphrase = passphrase
            backupPassphraseConfirm = ""
            backupError = ""
        } catch {
            backupError = error.localizedDescription
        }
    }

    private func performRestore() {
        guard let url = restoreURL else { return }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            try BackupManager.restore(from: data, passphrase: restorePassphrase)
            auth.reloadSavedAccounts()
            restoreError = ""
            restorePassphrase = ""
            showRestoreSheet = false
            restoreSuccess = true
        } catch {
            restoreError = error.localizedDescription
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
        showLinkPreviews = true
        hapticsEnabled = true
        hapticStrength = 1.0
        feedTabIcon = "house"
        feedTabLabel = "Home"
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
        uiFont = .system
        uiFontScale = 1.0
        titleFont = .system
        titleFontScale = 1.0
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
        listenBrainzToken = ""
    }
}

struct IconPickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    private let symbols: [String] = [
        "house", "house.fill", "star", "star.fill", "heart", "heart.fill",
        "bolt", "bolt.fill", "flame", "flame.fill", "leaf", "leaf.fill",
        "moon", "moon.fill", "sun.max", "sun.max.fill", "cloud", "cloud.fill",
        "music.note", "music.note.house", "camera", "camera.fill", "photo",
        "photo.fill", "book", "book.fill", "pencil", "pencil.circle",
        "tray", "tray.fill", "bell", "bell.fill", "flag", "flag.fill",
        "tag", "tag.fill", "gift", "gift.fill", "cart", "cart.fill",
        "person", "person.fill", "person.crop.circle", "person.crop.circle.fill",
        "gear", "gearshape", "gearshape.fill", "sparkles", "wand.and.stars",
        "magnifyingglass", "ellipsis", "plus", "plus.circle", "plus.circle.fill",
        "message", "message.fill", "bubble.left", "bubble.left.fill",
        "paperplane", "paperplane.fill", "bookmark", "bookmark.fill"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))], spacing: 12) {
                    ForEach(symbols, id: \.self) { sym in
                        Button {
                            selection = sym
                            dismiss()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: sym)
                                    .font(.title2)
                                    .foregroundStyle(selection == sym ? theme.color : .primary)
                                Text(sym)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(width: 70, height: 70)
                            .glassEffect(.clear, in: .rect(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(selection == sym ? theme.color : .clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("Choose an icon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
