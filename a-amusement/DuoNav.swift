//
//  DuoNav.swift
//  a-amusement
//

import Combine
import Foundation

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
