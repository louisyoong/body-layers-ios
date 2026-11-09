import AuthenticationServices
import SwiftUI

/// Settings → Account. Signing in is optional: every atlas works without an account.
struct AccountSection: View {
    @EnvironmentObject private var account: AccountStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var confirmingDelete = false

    var body: some View {
        Section {
            switch account.state {
            case .signedOut:
                VStack(alignment: .leading, spacing: 12) {
                    Text("Optional. Everything in Body Layers works without an account. Sign in to keep your profile in your private iCloud.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    SignInWithAppleButton(.continue) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        account.handleSignIn(result)
                    }
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .frame(height: 44)
                }
                .padding(.vertical, 4)

            case .signedIn(let user):
                LabeledContent("Name", value: user.displayName ?? "Apple ID user")
                if let email = user.email {
                    LabeledContent("Email", value: email)
                }
                Button("Sign Out") {
                    account.signOut()
                }
                Button("Delete Account", role: .destructive) {
                    confirmingDelete = true
                }
                .disabled(account.isWorking)
            }

            if account.isWorking {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Deleting your account…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            if let error = account.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        } header: {
            Text("Account")
        }
        .alert("Delete your account?", isPresented: $confirmingDelete) {
            Button("Delete Account", role: .destructive) {
                Task { await account.deleteAccount() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes your Body Layers profile from iCloud and disconnects Sign in with Apple. You can create a new account at any time.")
        }
    }
}
