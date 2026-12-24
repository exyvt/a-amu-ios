//
//  StreakCalendarView.swift
//  a-amusement
//

import SwiftUI
import UIKit

struct StreakCalendarView: View {
    @EnvironmentObject var streaks: StreakStore
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    let username: String
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var month: Date = Date()
    @State private var showShareDialog = false
    @State private var sharePayload: SharePayload?
    @State private var makingSnapshot = false
    @State private var postingStreak = false
    @State private var streakPostError: String?

    private let cal = Calendar.current

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        summaryCard
                        calendarCard
                        legend
                    }
                    .padding()
                }
            }
            .navigationTitle("Streak calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showShareDialog = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(makingSnapshot || postingStreak)
                }
            }
            .overlay {
                if makingSnapshot || postingStreak {
                    ProgressView()
                        .padding(14)
                        .glassEffect(.clear, in: .circle)
                }
            }
            .confirmationDialog("Share streak", isPresented: $showShareDialog, titleVisibility: .visible) {
                Button("Share on a-amu") {
                    Task { await shareStreakAsPost() }
                }
                Button("Share screenshot (iOS)") {
                    Task { await shareStreakScreenshot() }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Could not share", isPresented: .init(get: { streakPostError != nil }, set: { if !$0 { streakPostError = nil } })) {
                Button("OK", role: .cancel) { streakPostError = nil }
            } message: {
                Text(streakPostError ?? "")
            }
            .sheet(item: $sharePayload) { payload in
                ActivityView(items: payload.items)
            }
            .task(id: username) {
                await streaks.recordOpen(username: username)
            }
        }
        .tint(theme.color)
    }

    // MARK: - Summary

    private var summaryCard: some View {
        HStack(spacing: 0) {
            stat(value: "\(streaks.streak())", label: "Current", icon: "flame.fill", color: .orange)
            Divider().frame(height: 44)
            stat(value: "\(streaks.bestStreak)", label: "Best", icon: "trophy.fill", color: .yellow)
            Divider().frame(height: 44)
            stat(value: "\(streaks.activeDays.count)", label: "Active days", icon: "calendar", color: theme.color)
        }
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
    }

    private func stat(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.weight(.bold))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Calendar

    private var calendarCard: some View {
        VStack(spacing: 14) {
            HStack {
                Button { shift(-1) } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                Spacer()
                Text(monthTitle)
                    .font(.headline)
                Spacer()
                Button { shift(1) } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .disabled(isCurrentMonth)
                .opacity(isCurrentMonth ? 0.3 : 1)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 8) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, s in
                    Text(s)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayCell(date)
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .glassEffect(.clear, in: .rect(cornerRadius: 22, style: .continuous))
    }

    private func dayCell(_ date: Date) -> some View {
        let key = StreakStore.dayKey(date)
        let active = streaks.activeDays.contains(key)
        let isToday = cal.isDateInToday(date)
        let isFuture = date > Date()
        return ZStack {
            if active {
                Circle().fill(theme.color)
            } else if isToday {
                Circle().stroke(theme.color.opacity(0.7), lineWidth: 1.5)
            }
            Text("\(cal.component(.day, from: date))")
                .font(.footnote.weight(active || isToday ? .semibold : .regular))
                .foregroundStyle(active ? Color.white : (isFuture ? Color.secondary.opacity(0.4) : Color.primary))
        }
        .frame(height: 36)
    }

    private var legend: some View {
        HStack(spacing: 18) {
            HStack(spacing: 6) {
                Circle().fill(theme.color).frame(width: 12, height: 12)
                Text("Active day").font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 6) {
                Circle().stroke(theme.color.opacity(0.7), lineWidth: 1.5).frame(width: 12, height: 12)
                Text("Today").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private var monthStart: Date {
        cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month
    }

    private var currentMonthStart: Date {
        cal.date(from: cal.dateComponents([.year, .month], from: Date())) ?? Date()
    }

    private var isCurrentMonth: Bool {
        cal.isDate(monthStart, equalTo: currentMonthStart, toGranularity: .month)
    }

    private var monthTitle: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: month)
    }

    private var weekdaySymbols: [String] {
        let syms = cal.veryShortWeekdaySymbols
        let start = cal.firstWeekday - 1
        return Array(syms[start...] + syms[..<start])
    }

    private var cells: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: monthStart) else { return [] }
        let firstWeekday = cal.component(.weekday, from: monthStart)
        let leading = (firstWeekday - cal.firstWeekday + 7) % 7
        var out: [Date?] = Array(repeating: nil, count: leading)
        for d in range {
            if let date = cal.date(byAdding: .day, value: d - 1, to: monthStart) {
                out.append(date)
            }
        }
        return out
    }

    private func shift(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: monthStart) {
            month = m
        }
    }

    private func shareStreakAsPost() async {
        guard let token = auth.token else {
            streakPostError = "Log in to post."
            return
        }
        postingStreak = true
        defer { postingStreak = false }
        do {
            let content = "🔥 I'm on a \(streaks.streak())-day streak on a-amusement! \(streaks.activeDays.count) active days."
            _ = try await APIClient.createPost(token: token, content: content, image: nil, filename: nil)
        } catch {
            streakPostError = error.localizedDescription
        }
    }

    private func shareStreakScreenshot() async {
        makingSnapshot = true
        let image = await StreakSnapshot.makeImage(
            username: username,
            streak: streaks.streak(),
            best: streaks.bestStreak,
            activeDays: streaks.activeDays.count,
            themeRaw: UserDefaults.standard.string(forKey: "theme") ?? "blue"
        )
        makingSnapshot = false
        if let image {
            sharePayload = SharePayload(items: [image])
        }
    }
}

// MARK: - Snapshot

enum StreakSnapshot {
    @MainActor
    static func makeImage(username: String, streak: Int, best: Int, activeDays: Int, themeRaw: String) async -> UIImage? {
        let accent = AppTheme(rawValue: themeRaw)?.color ?? .blue
        let content = StreakSnapshotView(username: username, streak: streak, best: best, activeDays: activeDays, accent: accent)
            .frame(width: 340)
            .padding(20)
            .background(
                LinearGradient(
                    colors: [accent.opacity(0.28), Color.white, accent.opacity(0.14)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        return renderer.uiImage
    }
}

struct StreakSnapshotView: View {
    let username: String
    let streak: Int
    let best: Int
    let activeDays: Int
    let accent: Color

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Image(systemName: "flame.fill").foregroundStyle(.orange)
                Text("@\(username)").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.black.opacity(0.88))
                Spacer()
                Text("a-amu").font(.system(size: 11, weight: .bold)).foregroundStyle(accent)
            }
            Text("\(streak)").font(.system(size: 64, weight: .bold)).foregroundStyle(accent)
            Text("day streak").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color.black.opacity(0.7))
            HStack(spacing: 24) {
                VStack(spacing: 2) {
                    Text("\(best)").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.black.opacity(0.88))
                    Text("Best").font(.system(size: 11)).foregroundStyle(Color.black.opacity(0.55))
                }
                VStack(spacing: 2) {
                    Text("\(activeDays)").font(.system(size: 20, weight: .bold)).foregroundStyle(Color.black.opacity(0.88))
                    Text("Active days").font(.system(size: 11)).foregroundStyle(Color.black.opacity(0.55))
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.88)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(accent.opacity(0.35), lineWidth: 1))
    }
}
