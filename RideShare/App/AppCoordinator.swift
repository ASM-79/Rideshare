import SwiftUI

enum AppRoute: Equatable {
    case splash
    case auth
    case roleSelection(email: String, password: String, name: String)
    case rider(user: AppUser)
    case driver(user: AppUser)
}

/// Single source of truth for top-level navigation.
@Observable
final class AppCoordinator {
    var route: AppRoute = .splash

    private let authService: AuthService
    private let userService: UserService

    init(authService: AuthService = .shared, userService: UserService = .shared) {
        self.authService = authService
        self.userService = userService
    }

    // MARK: - Boot

    func start() async {
        do {
            let userId = try await authService.currentUserId()
            let user   = try await userService.getUser(id: userId)
            route = user.role == .rider ? .rider(user: user) : .driver(user: user)
        } catch {
            route = .auth
        }
    }

    // MARK: - Auth Events

    func didSignIn(user: AppUser) {
        route = user.role == .rider ? .rider(user: user) : .driver(user: user)
    }

    func needsRoleSelection(email: String, password: String, name: String) {
        route = .roleSelection(email: email, password: password, name: name)
    }

    func didSignOut() {
        route = .auth
    }
}
