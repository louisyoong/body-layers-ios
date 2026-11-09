import AuthenticationServices
import CloudKit
import Foundation
import UIKit

struct UserAccount: Codable, Equatable, Sendable {
    /// Apple's stable, app-scoped user identifier.
    let userID: String
    var displayName: String?
    var email: String?
}

/// Optional account for Body Layers, backed by Sign in with Apple. The first sign-in
/// creates the account (Apple shares the name and email only that once), later ones log
/// in. The profile lives in the user's private iCloud database, so storage costs count
/// against their iCloud, not ours.
///
/// Deleting an account must also revoke the Sign in with Apple token (App Review
/// guideline 5.1.1(v)). That needs our private key, so it happens on a small server —
/// see `server/apple-revoke-worker` — whose URL goes in Info.plist's `AccountRevokeURL`.
@MainActor
final class AccountStore: ObservableObject {
    enum State: Equatable {
        case signedOut
        case signedIn(UserAccount)
    }

    @Published private(set) var state: State = .signedOut
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    private static let containerID = "iCloud.com.louisyoong.humanatlas"
    private static let profileRecordType = "UserProfile"
    private static let profileRecordID = CKRecord.ID(recordName: "profile")
    private static let keychainKey = "account"

    private let keychain = KeychainStore(service: "com.louisyoong.humanatlas.account")
    private var revokedObserver: NSObjectProtocol?

    private var database: CKDatabase {
        CKContainer(identifier: Self.containerID).privateCloudDatabase
    }

    private var revokeURL: URL? {
        guard let string = Bundle.main.object(forInfoDictionaryKey: "AccountRevokeURL") as? String,
              !string.isEmpty else { return nil }
        return URL(string: string)
    }

    init() {
        if let data = keychain.read(Self.keychainKey),
           let saved = try? JSONDecoder().decode(UserAccount.self, from: data) {
            state = .signedIn(saved)
        }
        // Someone can stop using Sign in with Apple for this app from iOS Settings.
        revokedObserver = NotificationCenter.default.addObserver(
            forName: ASAuthorizationAppleIDProvider.credentialRevokedNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.forgetLocally() }
        }
        Task { await refreshCredentialState() }
    }

    // MARK: - Sign in / log in

    /// Completion handler for `SignInWithAppleButton`.
    func handleSignIn(_ result: Result<ASAuthorization, Error>) {
        errorMessage = nil
        switch result {
        case .failure(let error):
            if (error as? ASAuthorizationError)?.code != .canceled {
                errorMessage = "Couldn't sign in with Apple. Please try again."
            }
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
            let fresh = UserAccount(
                userID: credential.user,
                displayName: Self.displayName(from: credential.fullName),
                email: credential.email
            )
            signIn(fresh)
            Task { await syncProfile(with: fresh) }
        }
    }

    func signOut() {
        forgetLocally()
    }

    // MARK: - Delete account

    func deleteAccount() async {
        guard case .signedIn = state else { return }
        isWorking = true
        errorMessage = nil
        defer { isWorking = false }

        // 1. Revoke Sign in with Apple. Apple needs a fresh authorization code for this,
        //    so the user confirms with Face ID once more.
        if let revokeURL {
            do {
                let credential = try await AppleIDAuthorizer().authorize()
                guard let codeData = credential.authorizationCode,
                      let code = String(data: codeData, encoding: .utf8) else {
                    throw AccountError.missingAuthorizationCode
                }
                try await Self.revoke(code: code, at: revokeURL)
            } catch let error as ASAuthorizationError where error.code == .canceled {
                return
            } catch {
                errorMessage = "Couldn't delete your account. Check your connection and try again."
                return
            }
        }

        // 2. Remove the profile from the user's iCloud. A missing record is fine.
        do {
            _ = try await database.deleteRecord(withID: Self.profileRecordID)
        } catch let error as CKError where error.code == .unknownItem {
            // Never saved (e.g. iCloud was off) — nothing to delete.
        } catch let error as CKError where Self.isICloudUnavailable(error) {
            // Signed out of iCloud: there's nothing of theirs we can reach or keep.
        } catch {
            errorMessage = "Couldn't remove your data from iCloud. Please try again."
            return
        }

        // 3. Forget the account on this device.
        forgetLocally()
    }

    // MARK: - Private

    private func signIn(_ account: UserAccount) {
        state = .signedIn(account)
        if let data = try? JSONEncoder().encode(account) {
            keychain.write(data, for: Self.keychainKey)
        }
    }

    private func forgetLocally() {
        keychain.delete(Self.keychainKey)
        state = .signedOut
    }

    private func refreshCredentialState() async {
        guard case .signedIn(let account) = state else { return }
        let credentialState = try? await ASAuthorizationAppleIDProvider().credentialState(forUserID: account.userID)
        if credentialState == .revoked || credentialState == .notFound {
            forgetLocally()
        }
    }

    /// Apple only sends the name and email on the very first sign-in, so merge what we
    /// got now with what iCloud already has, and save the result back.
    private func syncProfile(with fresh: UserAccount) async {
        do {
            let record: CKRecord
            do {
                record = try await database.record(for: Self.profileRecordID)
            } catch let error as CKError where error.code == .unknownItem {
                record = CKRecord(recordType: Self.profileRecordType, recordID: Self.profileRecordID)
                record["createdAt"] = Date()
            }
            let merged = UserAccount(
                userID: fresh.userID,
                displayName: fresh.displayName ?? record["displayName"] as? String,
                email: fresh.email ?? record["email"] as? String
            )
            record["appleUserID"] = merged.userID
            record["displayName"] = merged.displayName
            record["email"] = merged.email
            _ = try await database.save(record)
            if case .signedIn(let current) = state, current.userID == merged.userID {
                signIn(merged)
            }
        } catch {
            // iCloud off or offline: the account still works on this device.
        }
    }

    private static func revoke(code: String, at url: URL) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["authorizationCode": code])
        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AccountError.revokeFailed
        }
    }

    private static func displayName(from components: PersonNameComponents?) -> String? {
        guard let components else { return nil }
        let name = PersonNameComponentsFormatter().string(from: components)
        return name.isEmpty ? nil : name
    }

    private static func isICloudUnavailable(_ error: CKError) -> Bool {
        [.notAuthenticated, .accountTemporarilyUnavailable].contains(error.code)
    }

    private enum AccountError: Error {
        case missingAuthorizationCode
        case revokeFailed
    }
}

/// Runs one Sign in with Apple request outside of `SignInWithAppleButton` — used to get a
/// fresh authorization code when deleting the account.
@MainActor
private final class AppleIDAuthorizer: NSObject, ASAuthorizationControllerDelegate,
    ASAuthorizationControllerPresentationContextProviding {
    private var continuation: CheckedContinuation<ASAuthorizationAppleIDCredential, Error>?

    func authorize() async throws -> ASAuthorizationAppleIDCredential {
        let controller = ASAuthorizationController(
            authorizationRequests: [ASAuthorizationAppleIDProvider().createRequest()]
        )
        controller.delegate = self
        controller.presentationContextProvider = self
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            controller.performRequests()
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
            continuation?.resume(returning: credential)
        } else {
            continuation?.resume(throwing: ASAuthorizationError(.failed))
        }
        continuation = nil
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
