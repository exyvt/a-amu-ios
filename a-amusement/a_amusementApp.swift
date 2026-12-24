//
//  a_amusementApp.swift
//  a-amusement
//
//  Created by Lilith Tuczai on 2026. 07. 23..
//

import SwiftUI

@main
struct a_amusementApp: App {
    @StateObject private var auth = AuthStore()
    @StateObject private var streaks = StreakStore()
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("appearance") private var appearance: AppAppearance = .system
    @AppStorage("uiFont") private var uiFont: FontChoice = .system
    @AppStorage("uiFontScale") private var uiFontScale: Double = 1.0

    init() {
        UserDefaults.standard.register(defaults: [
            "accentR": 0.0,
            "accentG": 0.478,
            "accentB": 1.0,
            "gradientIntensity": 0.7,
            "showPostImages": true,
            "hapticStrength": 1.0,
            "feedTabIcon": "house",
            "feedTabLabel": "Home",
            "listenBrainzSpotify": true,
            "hapticsEnabled": true,
            "showRepostButton": true,
            "showStreakBar": true,
            "notifyPosts": true,
            "notifyLikes": true,
            "notifyReposts": true,
            "notifyComments": true,
            "notifyMentions": true,
            "notifyFollows": true,
            "notificationPreview": true,
            "notificationSound": true,
            "notificationBadge": true,
            "confirmLogout": true,
            "confirmDeletePost": true,
            "postCornerRadius": 16.0,
            "postFontScale": 1.0,
            "showAvatarsInFeed": true,
            "showRepostedBy": true,
            "relativeDates": false,
            "hideLikeCounts": false,
            "compactCards": false,
            "showJoinDate": true,
            "tabBarLabels": true,
            "tabBarSwipe": true,
            "feedPageSize": 20,
            "imageCornerRadius": 12.0,
            "showShareButton": true,
            "confirmDeleteComment": true,
            "defaultSearchType": "all",
            "pollIntervalMinutes": 1,
            "notifyReleases": true,
            "postFont": "system",
            "usernameFont": "system",
            "commentFont": "system",
            "tabBarFont": "system",
            "usernameFontScale": 1.0,
            "commentFontScale": 1.0,
            "tabBarFontScale": 1.0,
            "uiFont": "system",
            "uiFontScale": 1.0,
            "titleFont": "system",
            "titleFontScale": 1.0,
            "postLineSpacing": 2.0,
            "showTimestamps": true,
            "showCommentCount": true,
            "showDisplayNameInPosts": true,
            "rememberLastTab": true,
            "animationsEnabled": true,
            "likeAnimations": true,
            "repostAnimations": true,
            "commentAnimations": true,
            "postAnimations": true,
            "animationSpeed": 1.0,
            "imageMaxHeight": 260.0,
            "showBio": true,
            "searchLimit": 20,
            "trendsLimit": 20,
            "notificationsPageSize": 20,
            "showTrendsInSearch": true,
            "searchAutoFocus": true,
            "showProfileStats": true,
            "showShareOnCards": true
        ])
        _ = CustomFontStore.shared
        NotificationService.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .environmentObject(streaks)
                .tint(theme.color)
                .preferredColorScheme(appearance.colorScheme)
                .font(uiFont.font(size: 17 * uiFontScale))
        }
    }
}
