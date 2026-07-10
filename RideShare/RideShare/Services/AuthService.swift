import Foundation
import Amplify
import AWSCognitoAuthPlugin

/// Wraps Amplify.Auth (Cognito). All methods throw on failure.
final class AuthService {
    static let shared = AuthService()
    private init() {}

    // MARK: - Sign Up

    /// Creates a Cognito user. Returns true when confirmation is needed, false when auto-confirmed.
    func signUp(email: String, password: String, name: String) async throws -> Bool {
        let options = AuthSignUpRequest.Options(userAttributes: [
            AuthUserAttribute(.email, value: email),
            AuthUserAttribute(.name, value: name)
        ])
        let result = try await Amplify.Auth.signUp(
            username: email,
            password: password,
            options: options
        )
        switch result.nextStep {
        case .confirmUser:
            return true   // confirmation code required
        case .done:
            return false  // auto-confirmed
        default:
            return false
        }
    }

    func confirmSignUp(email: String, code: String) async throws {
        _ = try await Amplify.Auth.confirmSignUp(for: email, confirmationCode: code)
    }

    // MARK: - Sign In / Out

    func signIn(email: String, password: String) async throws {
        // Skip re-auth only if the cached session already belongs to this email
        // (e.g. continuing straight from sign-up/onboarding). Any other case —
        // including a different email/password typed at the login screen —
        // must go through a real Cognito credential check below.
        if let current = try? await Amplify.Auth.getCurrentUser(),
           current.username.caseInsensitiveCompare(email) == .orderedSame {
            return
        }
        if (try? await Amplify.Auth.getCurrentUser()) != nil {
            await signOut()
        }
        let result = try await Amplify.Auth.signIn(username: email, password: password)
        guard result.isSignedIn else {
            throw AuthServiceError.signInIncomplete
        }
    }

    func signOut() async {
        _ = await Amplify.Auth.signOut()
    }

    // MARK: - Session

    /// Returns the current Cognito user ID (sub), throws if unauthenticated.
    func currentUserId() async throws -> String {
        let user = try await Amplify.Auth.getCurrentUser()
        return user.userId
    }

    func fetchName() async -> String {
        let attributes = (try? await Amplify.Auth.fetchUserAttributes()) ?? []
        return attributes.first(where: { $0.key == .name })?.value ?? ""
    }

    var isSignedIn: Bool {
        get async {
            (try? await Amplify.Auth.getCurrentUser()) != nil
        }
    }
}

enum AuthServiceError: LocalizedError {
    case signInIncomplete
    case notSignedIn

    var errorDescription: String? {
        switch self {
        case .signInIncomplete: return "Sign-in requires additional steps."
        case .notSignedIn:      return "No authenticated user."
        }
    }
}
