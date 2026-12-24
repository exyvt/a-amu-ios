//
//  FontPickerView.swift
//  a-amusement
//

import SwiftUI
import UniformTypeIdentifiers

struct FontPickerView: View {
    let title: String
    @Binding var selection: FontChoice
    @AppStorage("theme") private var theme: AppTheme = .blue
    @ObservedObject private var store = CustomFontStore.shared
    @State private var showImporter = false
    @State private var importError: String?

    var body: some View {
        ZStack {
            AccentGradientBackground()
            List {
                Section("Built-in") {
                    ForEach(AppFontOption.allCases) { opt in
                        row(
                            choice: FontChoice(opt.rawValue),
                            name: opt.displayName,
                            previewFont: opt.font(size: 18),
                            previewSmall: opt.font(size: 13)
                        )
                    }
                }

                Section {
                    if store.fonts.isEmpty {
                        Text("Add a .ttf or .otf font file from Files.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.fonts) { f in
                        row(
                            choice: FontChoice(f.postScriptName),
                            name: f.displayName,
                            previewFont: .custom(f.postScriptName, size: 18),
                            previewSmall: .custom(f.postScriptName, size: 13)
                        )
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                store.remove(f)
                                if selection.rawValue == f.postScriptName {
                                    selection = .system
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    Button {
                        importError = nil
                        showImporter = true
                    } label: {
                        Label("Add TTF / OTF font", systemImage: "plus.circle.fill")
                            .foregroundStyle(theme.color)
                    }
                } header: {
                    Text("Your fonts")
                } footer: {
                    if let importError {
                        Text(importError).foregroundStyle(.red)
                    } else {
                        Text("Custom fonts are copied into the app. Swipe left to delete one.")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.font, .ttfFont, .otfFont],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                do {
                    let font = try store.install(from: url)
                    selection = FontChoice(font.postScriptName)
                } catch {
                    importError = error.localizedDescription
                }
            case .failure(let error):
                importError = error.localizedDescription
            }
        }
    }

    private func row(choice: FontChoice, name: String, previewFont: Font, previewSmall: Font) -> some View {
        Button {
            selection = choice
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(previewFont)
                        .foregroundStyle(.primary)
                    Text("@a-amu #hashtag")
                        .font(previewSmall)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if selection == choice {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(theme.color)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
    }
}
