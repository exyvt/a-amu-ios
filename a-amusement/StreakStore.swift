//
//  StreakStore.swift
//  a-amusement
//

import Combine
import Foundation
import UserNotifications

@MainActor
final class StreakStore: ObservableObject {
    @Published var activeDays: Set<String> = []

    private var loadedFor: String?
    private static let reminderId = "streak-reminder"

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    // MARK: - Day keys

    static func dayKey(_ date: Date) -> String {
        dayFormatter.string(from: date)
    }

    static func date(fromKey key: String) -> Date? {
        dayFormatter.date(from: key)
    }

    // MARK: - Loading

    private var cacheKey: String? {
        loadedFor.map { "streakDays_\($0)" }
    }

    private func persist() {
        guard let key = cacheKey else { return }
        UserDefaults.standard.set(Array(activeDays), forKey: key)
    }

    func load(username: String, force: Bool = false) {
        if loadedFor != username || force {
            if let cached = UserDefaults.standard.stringArray(forKey: "streakDays_\(username)") {
                activeDays = Set(cached)
            } else {
                activeDays = []
            }
            loadedFor = username
        }
    }

    /// Marks today as active. Call this when the app is opened by a logged-in user.
    func recordOpen(username: String) async {
        load(username: username)
        activeDays.insert(Self.dayKey(Date()))
        persist()
        await scheduleReminderIfNeeded()
    }

    func clear() {
        activeDays = []
        loadedFor = nil
    }

    // MARK: - Calculations

    func streak(asOf date: Date = Date()) -> Int {
        let cal = Calendar.current
        var day = cal.startOfDay(for: date)
        if !activeDays.contains(Self.dayKey(day)) {
            guard let y = cal.date(byAdding: .day, value: -1, to: day),
                  activeDays.contains(Self.dayKey(y)) else { return 0 }
            day = y
        }
        var count = 0
        while activeDays.contains(Self.dayKey(day)) {
            count += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    var isActiveToday: Bool {
        activeDays.contains(Self.dayKey(Date()))
    }

    var bestStreak: Int {
        let cal = Calendar.current
        let dates = activeDays.compactMap { Self.date(fromKey: $0) }.sorted()
        var best = 0
        var run = 0
        var prev: Date?
        for d in dates {
            if let p = prev, let diff = cal.dateComponents([.day], from: p, to: d).day, diff == 1 {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            prev = d
        }
        return best
    }

    /// Seconds left until the current day ends (the deadline to keep a streak).
    var secondsUntilDayEnds: TimeInterval {
        let cal = Calendar.current
        let now = Date()
        guard let next = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: now)) else { return 0 }
        return max(0, next.timeIntervalSince(now))
    }

    // MARK: - Reminder

    func scheduleReminderIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderId])

        let n = streak()
        guard n > 3, !isActiveToday else { return }

        let secondsLeft = secondsUntilDayEnds
        guard secondsLeft > 0 else { return }

        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
            || settings.authorizationStatus == .provisional
            || settings.authorizationStatus == .ephemeral else { return }

        let content = UNMutableNotificationContent()
        content.title = "Your \(n)-day streak ends soon"
        content.body = "Open a-amusement before midnight to keep your streak alive."
        content.sound = .default

        // Fire 30 minutes before the streak dies, or in 5 seconds if we are already in the last hour.
        let delay = secondsLeft > 1800 ? secondsLeft - 1800 : 5
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let req = UNNotificationRequest(identifier: Self.reminderId, content: content, trigger: trigger)
        try? await center.add(req)
    }
}
