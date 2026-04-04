import Foundation

@Observable
final class AuthViewModel {
    // MARK: - State

    var email = ""
    var password = ""
    var confirmPassword = ""
    var name = ""
    var confirmationCode = ""

    var isLoading = false
    var errorMessage: String?

    // Driven by auth result → AppCoordinator
    var needsConfirmation = false
    var needsOnboarding = false  // Cognito auth succeeded but no DynamoDB record exists

    private let authService: AuthService
    private let userService: UserService

    init(authService: AuthService = .shared, userService: UserService = .shared) {
        self.authService = authService
        self.userService = userService
    }

    // MARK: - Actions

    func signIn() async -> AppUser? {
        guard validate(mode: .signIn) else { return nil }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await authService.signIn(email: email, password: password)
            let userId = try await authService.currentUserId()
            do {
                return try await userService.getUser(id: userId)
            } catch {
                // Cognito auth succeeded but no User record in DynamoDB (e.g. backend redeployed)
                needsOnboarding = true
                return nil
            }
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func signUp() async -> Bool {
        guard validate(mode: .signUp) else { return false }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let needsCode = try await authService.signUp(email: email, password: password, name: name)
            needsConfirmation = needsCode
            return !needsCode // true = immediately signed up (no confirm step)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func confirmSignUp() async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await authService.confirmSignUp(email: email, code: confirmationCode)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Called after successful sign-up + confirmation — creates the User record in DynamoDB.
    func createUserRecord(role: UserRole) async -> AppUser? {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await authService.signIn(email: email, password: password)
            let userId = try await authService.currentUserId()
            return try await userService.createUser(id: userId, email: email, name: name, role: role)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    // MARK: - Validation

    private enum Mode { case signIn, signUp }

    private func validate(mode: Mode) -> Bool {
        errorMessage = nil
        guard !email.isEmpty, email.contains("@") else {
            errorMessage = "Enter a valid email."
            return false
        }
        guard password.count >= 8 else {
            errorMessage = "Password must be at least 8 characters."
            return false
        }
        if mode == .signUp {
            guard !name.isEmpty else {
                errorMessage = "Enter your name."
                return false
            }
            guard password == confirmPassword else {
                errorMessage = "Passwords don't match."
                return false
            }
        }
        return true
    }
}
