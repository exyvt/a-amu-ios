//
//  DraftsView.swift
//  a-amusement
//

import SwiftUI

struct DraftsView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @AppStorage("theme") private var theme: AppTheme = .blue
    @State private var drafts: [PostDraft] = DraftStore.load()
    @State private var selected: PostDraft?

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                if drafts.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "doc.text")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No drafts yet.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(drafts) { draft in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(draft.text.isEmpty ? "(empty)" : draft.text)
                                    .lineLimit(3)
                                    .font(.body)
                                Text(draft.createdAt, style: .date)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                NotificationCenter.default.post(name: .draftSelected, object: draft)
                                dismiss()
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    DraftStore.remove(id: draft.id)
                                    drafts = DraftStore.load()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Drafts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(theme.color)
    }
}