import SwiftUI

/// Top-level router. Driven entirely by AppCoordinator.route.
struct RootView: View {
    @State private var coordinator = AppCoordinator()

    var body: some View {
        Group {
            switch coordinator.route {
            case .splash:
                SplashView()

            case .auth:
                LoginView(coordinator: coordinator)

            case .roleSelection(let email, let password, let name):
                RoleSelectionView(
                    coordinator: coordinator,
                    email: email,
                    password: password,
                    name: name
                )

            case .home(let user):
                NavigationStack {
                    HomeView(user: user, coordinator: coordinator)
                }

            case .rider(let user):
                NavigationStack {
                    RiderMapView(user: user, coordinator: coordinator)
                }

            case .driver(let user):
                NavigationStack {
                    DriverMapView(user: user, coordinator: coordinator)
                }
            }
        }
        .task { await coordinator.start() }
    }
}

// MARK: - Splash

private struct SplashView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "car.fill")
                .font(.system(size: 72))
                .foregroundStyle(.blue)
            Text("RideShare")
                .font(.largeTitle.bold())
            ProgressView()
                .padding(.top, 8)
        }
    }
}
