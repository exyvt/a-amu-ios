//
//  TrendsView.swift
//  a-amusement
//

import SwiftUI

struct TrendsView: View {
    @AppStorage("theme") private var theme: AppTheme = .blue
    @AppStorage("trendsLimit") private var trendsLimit = 20
    @State private var trends: [Trend] = []
    @State private var loading = false
    @State private var error: String?

    var body: some View {
        ZStack {
            AccentGradientBackground()
            if loading && trends.isEmpty {
                ProgressView().tint(theme.color)
            } else if let error, trends.isEmpty {
                Text(error).foregroundStyle(.red).font(.footnote)
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(trends) { t in
                            NavigationLink {
                                SearchView(initialQuery: t.query)
                            } label: {
                                HStack {
                                    Image(systemName: "number")
                                        .foregroundStyle(theme.color)
                                    VStack(alignment: .leading) {
                                        Text(t.label).font(.headline)
                                        Text("\(t.posts) posts · \(t.likes) likes")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                }
                                .padding()
                                .glassEffect(.clear, in: .rect(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Trends")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = true
        error = nil
        defer { loading = false }
        do {
            trends = try await APIClient.trends(limit: trendsLimit)
        } catch {
            guard !isTaskCancellation(error) else { return }
            self.error = error.localizedDescription
        }
    }
}