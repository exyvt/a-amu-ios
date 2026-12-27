//
//  MeView.swift
//  a-amusement
//

import SwiftUI

struct MeView: View {
    @EnvironmentObject var auth: AuthStore
    @EnvironmentObject var streaks: StreakStore
    @State private var showSettings = false
    @State private var showProfile = false
    @State private var showStreak = false
    @State private var showSwitcher = false
    @State private var openedProfile: String?
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("showStreakBar") private var showStreakBar = true
    @AppStorage("showJoinDate") private var showJoinDate = true
    @AppStorage("showBio") private var showBio = true
    @AppStorage("titleFont") private var titleFont: FontChoice = .system
    @AppStorage("titleFontScale") private var titleFontScale: Double = 1.0

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                ScrollView {
                    if let u = auth.user {
                        VStack(spacing: 16) {
                            if showStreakBar {
                                streakBar
                            }
                            profilePictureCard(u)
                            infoCard(u)
                            actionsCard
                            footer
                        }
                        .padding()
                        .padding(.bottom, 80)
                        .readableWidth(860)
                    } else if auth.isGuest {
                        VStack(spacing: 16) {
                            guestCard
                            guestActions
                            footer
                        }
                        .padding()
                        .padding(.bottom, 80)
                        .readableWidth(860)
                    } else {
                        Text("Not logged in.")
                            .foregroundStyle(.secondary)
                            .padding()
                    }
                }
            }
            .navigationTitle("Me")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Me")
                        .font(titleFont.font(size: 17 * titleFontScale, weight: .semibold))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSwitcher = true } label: {
                        Image(systemName: "person.2")
                    }
                    .accessibilityLabel("Switch account")
                    .tint(theme.color)
                }
            }
            .sheet(isPresented: $showSwitcher) {
                AccountSwitcherView()
                    .environmentObject(auth)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showSettings) {
                SettingsView().environmentObject(auth)
            }
            .sheet(isPresented: $showStreak) {
                if let u = auth.user {
                    StreakCalendarView(username: u.username)
                        .environmentObject(streaks)
                        .environmentObject(auth)
                }
            }
            .navigationDestination(isPresented: $showProfile) {
                if let u = auth.user {
                    ProfileView(username: u.username)
                }
            }
            .navigationDestination(item: $openedProfile) { username in
                ProfileView(username: username)
            }
            .environment(\.openURL, OpenURLAction { url in
                let handled = RichText.handle(url, openUser: { openedProfile = $0 }, openTag: { _ in })
                return handled ? .handled : .systemAction
            })
        }
    }

    // MARK: - Logged in

    private var streakBar: some View {
        let n = streaks.streak()
        let active = streaks.isActiveToday
        let best = streaks.bestStreak
        let left = Int(streaks.secondsUntilDayEnds)
        let hours = left / 3600
        let mins = (left % 3600) / 60
        return Button { showStreak = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(
                        n > 0
                            ? AnyShapeStyle(LinearGradient(colors: [.yellow, .orange, .red], startPoint: .top, endPoint: .bottom))
                            : AnyShapeStyle(Color.secondary)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(n > 0 ? "\(n)-day streak" : "No active streak")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(streakSubtitle(n: n, active: active, best: best, hours: hours, mins: mins))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(theme.color.opacity(0.4), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Streak. Tap to see the calendar.")
    }

    private func streakSubtitle(n: Int, active: Bool, best: Int, hours: Int, mins: Int) -> String {
        if active {
            return "Opened today · Best: \(best) days"
        }
        if n > 0 {
            return "Ends in \(hours)h \(mins)m · Open the app to keep it · Best: \(best) days"
        }
        return "Open the app today to start a streak"
    }

    private func profilePictureCard(_ u: APIUser) -> some View {
        Button { showProfile = true } label: {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    AsyncImage(url: u.avatarURL) { img in
                        img.resizable().scaledToFill()
                    } placeholder: {
                        ZStack {
                            Rectangle().fill(.gray.opacity(0.2))
                            Image(systemName: "person.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .glassEffect(.clear, in: .rect(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(theme.color.opacity(0.55), lineWidth: 3)
                )
                .shadow(color: theme.color.opacity(0.25), radius: 16, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("View my profile")
    }

    private func infoCard(_ u: APIUser) -> some View {
        VStack(spacing: 6) {
            Text(u.display_name)
                .font(.title2.weight(.semibold))
            Text("@\(u.username)")
                .foregroundStyle(.secondary)
            if showBio, let bio = u.bio, !bio.isEmpty {
                Text(RichText.attributed(bio))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            if showJoinDate, let joined = u.created_at, !joined.isEmpty {
                Label("Joined \(joined.formattedDay)", systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
    }

    private var actionsCard: some View {
        VStack(spacing: 0) {
            Button { showProfile = true } label: {
                actionRow(icon: "person.crop.square", title: "View profile")
            }
            .buttonStyle(.plain)
            Divider()
            Button { showSettings = true } label: {
                actionRow(icon: "gearshape", title: "Settings")
            }
            .buttonStyle(.plain)
        }
        .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Guest

    private var guestCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 72))
                .foregroundStyle(theme.color)
            Text("Browsing as guest")
                .font(.title2.weight(.semibold))
            Text("Log in or sign up to post, like, and comment.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal)
        .glassEffect(.clear, in: .rect(cornerRadius: 24, style: .continuous))
    }

    private var guestActions: some View {
        VStack(spacing: 0) {
            Button { auth.exitGuestMode() } label: {
                actionRow(icon: "person.crop.circle.badge.plus", title: "Log in or sign up")
            }
            .buttonStyle(.plain)
            Divider()
            Button { showSettings = true } label: {
                actionRow(icon: "gearshape", title: "Settings")
            }
            .buttonStyle(.plain)
        }
        .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Shared

    private func actionRow(icon: String, title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(theme.color)
                .frame(width: 24)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .contentShape(Rectangle())
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Link(destination: URL(string: "https://app.a-amu.uk/settings.php")!) {
                Text("For more account settings, go to https://app.a-amu.uk/settings.php")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.color)
            }
            Button { openedProfile = "exyvt" } label: {
                HStack(spacing: 4) {
                    Text("Made with love by")
                    Text("@exyvt").fontWeight(.semibold)
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 8)
    }
}
