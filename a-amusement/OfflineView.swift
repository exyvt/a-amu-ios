//
//  OfflineView.swift
//  a-amusement
//

import SwiftUI

struct OfflineView: View {
    @EnvironmentObject var auth: AuthStore
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var showDraft = false
    @State private var showDrafts = false

    var body: some View {
        ZStack {
            AccentGradientBackground()
            VStack(spacing: 24) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("You're offline")
                    .font(.title2.weight(.bold))
                Text("Check your connection and try again. You can still draft posts while offline.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(spacing: 12) {
                    Button {
                        showDraft = true
                    } label: {
                        Label("Draft a post", systemImage: "square.and.pencil")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(theme.color)

                    Button {
                        showDrafts = true
                    } label: {
                        Label("View drafts", systemImage: "doc.text")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .tint(theme.color)
                }
                .padding(.horizontal)
            }
            .padding()
            .readableWidth(620)
        }
        .sheet(isPresented: $showDraft) {
            NewPostView()
                .environmentObject(auth)
        }
        .sheet(isPresented: $showDrafts) {
            DraftsView()
                .environmentObject(auth)
        }
    }
}