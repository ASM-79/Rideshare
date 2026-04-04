import SwiftUI
import MapKit

struct HomeView: View {
    let user: AppUser
    let coordinator: AppCoordinator

    @State private var menuOpen = false
    @AppStorage("driverOnlinePreference") private var isOnline = false
    @State private var position: MapCameraPosition = .userLocation(fallback: .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.3317, longitude: -122.0307),
            span:   MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    ))

    private let menuWidth: CGFloat = 300

    var body: some View {
        ZStack(alignment: .leading) {
            // ── Full-screen map ──────────────────────────────────────────────
            Map(position: $position) {
                UserAnnotation()
            }
            .mapControls {
                MapUserLocationButton()
                MapCompass()
                MapScaleView()
            }
            .ignoresSafeArea()

            // ── Dim overlay when menu open ───────────────────────────────────
            if menuOpen {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { closeMenu() }
                    .transition(.opacity)
                    .zIndex(1)
            }

            // ── Top-left hamburger ───────────────────────────────────────────
            VStack {
                HStack {
                    Button { toggleMenu() } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                            .background(.regularMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                    }
                    Spacer()
                }
                .padding(.leading, 16)
                .padding(.top, 8)
                Spacer()
            }
            .zIndex(menuOpen ? 0 : 2)

            // ── Bottom ride / drive picker ───────────────────────────────────
            VStack {
                Spacer()
                bottomPicker
            }
            .zIndex(menuOpen ? 0 : 2)

            // ── Side menu panel ──────────────────────────────────────────────
            SideMenuView(
                user:        user,
                coordinator: coordinator,
                isOpen:      $menuOpen
            )
            .frame(width: menuWidth)
            .offset(x: menuOpen ? 0 : -menuWidth)
            .zIndex(3)
        }
        .navigationBarHidden(true)
        .animation(.spring(duration: 0.3), value: menuOpen)
    }

    // MARK: - Bottom picker

    private var bottomPicker: some View {
        VStack(spacing: 0) {
            // Greeting row
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hi, \(user.name.components(separatedBy: " ").first ?? user.name)!")
                        .font(.title3.bold())
                    Text("What would you like to do?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 18)

            // Mode cards
            HStack(spacing: 14) {
                modeCard(
                    icon: "figure.wave",
                    title: "Ride",
                    subtitle: "Request a ride",
                    color: .blue
                ) {
                    coordinator.goToRider(user: user)
                }

                modeCard(
                    icon: "steeringwheel",
                    title: "Drive",
                    subtitle: isOnline ? "You're online" : "Go online & earn",
                    color: .green,
                    badge: isOnline ? "ONLINE" : nil
                ) {
                    coordinator.goToDriver(user: user)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 16, y: -4)
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
    }

    private func modeCard(
        icon: String,
        title: String,
        subtitle: String,
        color: Color,
        badge: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        Circle()
                            .fill(color.opacity(0.15))
                            .frame(width: 60, height: 60)
                        Image(systemName: icon)
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(color)
                    }
                    if let badge {
                        Text(badge)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(color)
                            .clipShape(Capsule())
                            .offset(x: 6, y: -2)
                    }
                }

                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(color.opacity(0.25), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func toggleMenu() {
        withAnimation(.spring(duration: 0.3)) { menuOpen.toggle() }
    }

    private func closeMenu() {
        withAnimation(.spring(duration: 0.3)) { menuOpen = false }
    }
}

#Preview {
    let user = AppUser(id: "preview", email: "rider@preview.com", name: "Alex Smith", role: .rider, phone: nil)
    NavigationStack {
        HomeView(user: user, coordinator: AppCoordinator())
    }
}
