import SwiftUI

enum AppRoute: Equatable {
    case splash
    case auth
    case roleSelection(email: String, password: String, name: String)
    case home(user: AppUser)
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
            route = .home(user: user)
        } catch {
            route = .auth
        }
    }

    // MARK: - Auth Events

    func didSignIn(user: AppUser) {
        route = .home(user: user)
    }

    func goHome(user: AppUser) {
        route = .home(user: user)
    }

    func goToRider(user: AppUser) {
        route = .rider(user: user)
    }

    func goToDriver(user: AppUser) {
        route = .driver(user: user)
    }

    func needsRoleSelection(email: String, password: String, name: String) {
        route = .roleSelection(email: email, password: password, name: name)
    }

    func didSignOut() {
        route = .auth
    }
}
