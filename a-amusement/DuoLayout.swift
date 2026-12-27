//
//  DuoLayout.swift
//  a-amusement
//

import Combine
import SwiftUI
import UIKit

enum DeviceLayout {
    /// iPhone Duo keeps the phone idiom on both displays, but reserves an 84 pt
    /// status column down the trailing edge and has a ~1.42 aspect ratio.
    /// Normal iPhones are taller (~2.17) and iPads are a different idiom.
    static func isDuo(size: CGSize, insets: EdgeInsets) -> Bool {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return false }
        if insets.trailing >= 60 { return true }
        let long = max(size.width, size.height)
        let short = min(size.width, size.height)
        guard short > 0 else { return false }
        return long / short < 1.6
    }
}

/// Shared state for the Duo side rail: search, notifications and unread count.
@MainActor
final class DuoNav: ObservableObject {
    @Published var isDuo = false
    @Published var showSearch = false
    @Published var showNotifications = false
    @Published var unread = 0

    func refreshUnread(token: String?) async {
        guard let token else {
            unread = 0
            return
        }
        if let r = try? await APIClient.notifications(token: token, limit: 1) {
            unread = r.unread
        }
    }
}
