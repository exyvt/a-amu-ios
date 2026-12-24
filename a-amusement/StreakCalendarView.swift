//
//  StreakCalendarView.swift
//  a-amusement
//

import SwiftUI

struct StreakCalendarView: View {
    @EnvironmentObject var streaks: StreakStore
    @Environment(\.dismiss) var dismiss
    let username: String
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var month: Date = Date()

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
}
