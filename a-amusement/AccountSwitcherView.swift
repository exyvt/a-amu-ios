//
//  AccountSwitcherView.swift
//  a-amusement
//

import SwiftUI

struct AccountSwitcherView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) var dismiss
    @State private var showAdd = false
    @AppStorage("theme") private var theme: AppTheme = .blue

    var body: some View {
        NavigationStack {
            List {
                ForEach(auth.savedAccounts, id: \.username) { acc in
                    accountRow(acc)
                }
                Button {
                    if auth.isGuest {
                        dismiss()
                        auth.exitGuestMode()
                    } else {
                        showAdd = true
                    }
                } label: {
                    Label(auth.isGuest ? "Log in or sign up" : "Add account", systemImage: "plus.circle")
                }
            }
            .navigationTitle("Switch account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAdd) {
                LoginView(showsGuestOption: false)
                    .environmentObject(auth)
            }
        }
        .tint(theme.color)
    }

    private func accountRow(_ acc: SavedAccount) -> some View {
        Button {
            auth.switchAccount(to: acc.username)
            dismiss()
        } label: {
            HStack {
                Circle()
                    .fill(theme.color.opacity(0.2))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Text(String(acc.username.prefix(1)).uppercased())
                            .font(.headline)
                            .foregroundStyle(theme.color)
                    )
                Text("@\(acc.username)")
                    .font(.body.weight(.semibold))
                Spacer()
                if auth.user?.username == acc.username {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(theme.color)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
