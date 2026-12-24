//
//  LoginView.swift
//  a-amusement
//

import SwiftUI
import UniformTypeIdentifiers

struct LoginView: View {
    @EnvironmentObject var auth: AuthStore
    @Environment(\.dismiss) private var dismiss
    var showsGuestOption: Bool = true
    @State private var mode: Mode = .password
    @State private var tokenText: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @AppStorage("theme") private var theme: AppTheme = .blue
    @Environment(\.colorScheme) private var scheme

    @State private var showRestorePicker = false
    @State private var restoreURL: URL?
    @State private var showRestoreSheet = false
    @State private var restorePassphrase = BackupPassphraseStore.load() ?? ""
    @State private var restoreError = ""
    @State private var restoreSuccess = false

    enum Mode: String, CaseIterable, Identifiable {
        case password = "Email & password"
        case token = "Token"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AccentGradientBackground()
                ScrollView {
                    VStack(spacing: 24) {
                        logoView
                            .padding(.top, 40)

                        Picker("Mode", selection: $mode) {
                            ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        .pickerStyle(.segmented)
                        .tint(theme.color)
                        .padding(.horizontal)

                        GlassEffectContainer {
                            VStack(spacing: 16) {
                                if mode == .token {
                                    SecureField("Personal token (aa_...)", text: $tokenText)
                                        .textContentType(.password)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .padding()
                                        .glassEffect(.clear, in: .rect(cornerRadius: 14))
                                    Button {
                                        Task { await auth.loginWithToken(tokenText) }
                                    } label: {
                                        Text("Log in with token")
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.glassProminent)
                                    .tint(theme.color)
                                } else {
                                    TextField("Email or username", text: $email)
                                        .textContentType(.username)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .padding()
                                        .glassEffect(.clear, in: .rect(cornerRadius: 14))
                                    SecureField("Password", text: $password)
                                        .textContentType(.password)
                                        .padding()
                                        .glassEffect(.clear, in: .rect(cornerRadius: 14))
                                    Button {
                                        Task { await auth.loginWithEmailPassword(email: email, password: password) }
                                    } label: {
                                        Text("Log in")
                                            .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(.glassProminent)
                                    .tint(theme.color)
                                }
                            }
                            .padding()
                        }

                        if auth.isLoading {
                            ProgressView().tint(theme.color)
                        }
                        if let err = auth.errorMessage {
                            Text(err).foregroundStyle(.red).font(.footnote).multilineTextAlignment(.center).padding(.horizontal)
                        }

                        if showsGuestOption {
                            VStack(spacing: 8) {
                                Button {
                                    auth.continueAsGuest()
                                } label: {
                                    Label("Browse as guest", systemImage: "eye")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.glass)
                                .tint(theme.color)
                                Text("Guests can browse, search, and read posts. Log in to post, like, and comment.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                            }
                            .padding(.horizontal)
                        }

                        VStack(spacing: 12) {
                            Button {
                                if let url = URL(string: "https://app.a-amu.uk/register.php") {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Text("Sign up")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)
                            .tint(theme.color)

                            Button {
                                showRestorePicker = true
                            } label: {
                                Text("Restore from backup")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glass)
                            .tint(theme.color)
                        }
                        .padding(.horizontal)

                    }
                    .readableWidth(620)
                }
            }
            .navigationBarHidden(true)
            .fileImporter(isPresented: $showRestorePicker, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
                if case .success(let urls) = result, let url = urls.first {
                    restoreURL = url
                    showRestoreSheet = true
                }
            }
            .sheet(isPresented: $showRestoreSheet) {
                NavigationStack {
                    Form {
                        SecureField("Passphrase", text: $restorePassphrase)
                        if !restoreError.isEmpty {
                            Text(restoreError).foregroundStyle(.red)
                        }
                        Button("Restore") { performRestore() }
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .navigationTitle("Restore backup")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") {
                                showRestoreSheet = false
                                restoreError = ""
                            }
                        }
                    }
                    .onAppear {
                        if restorePassphrase.isEmpty {
                            restorePassphrase = BackupPassphraseStore.load() ?? ""
                        }
                    }
                }
            }
            .alert("Restored", isPresented: $restoreSuccess) {
                Button("OK") {}
            } message: {
                Text("Settings restored. Restart the app to apply all changes.")
            }
        }
        .tint(theme.color)
        .onChange(of: auth.isLoggedIn) { _, loggedIn in
            if loggedIn { dismiss() }
        }
    }

    private func performRestore() {
        guard let url = restoreURL else { return }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            try BackupManager.restore(from: data, passphrase: restorePassphrase)
            auth.reloadSavedAccounts()
            restoreError = ""
            showRestoreSheet = false
            restoreSuccess = true
        } catch {
            restoreError = error.localizedDescription
        }
    }

    // The logo is white by default. Invert it on light mode so it stays visible.
    @ViewBuilder private var logoView: some View {
        if scheme == .light {
            logoImage.colorInvert()
        } else {
            logoImage
        }
    }

    private var logoImage: some View {
        Image("Logo")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: 260)
            .frame(height: 44)
            .accessibilityLabel("a-amusement")
    }
}
