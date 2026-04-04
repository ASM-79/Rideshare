import SwiftUI

struct SideMenuView: View {
    let user: AppUser
    let coordinator: AppCoordinator

    @AppStorage("driverOnlinePreference") private var isOnline: Bool = false
    @Binding var isOpen: Bool

    @State private var showProfile      = false
    @State private var showRideHistory  = false
    @State private var showDriveHistory = false
    @State private var showSavedRoutes  = false
    @State private var showSettings     = false

    var body: some View {
        ZStack(alignment: .leading) {
            // Panel background
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Profile header ───────────────────────────────────────────
                Button { showProfile = true; close() } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(Color.blue.opacity(0.15))
                                .frame(width: 56, height: 56)
                            Text(user.name.prefix(1).uppercased())
                                .font(.title2.bold())
                                .foregroundStyle(.blue)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.name)
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(user.email)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                }
                .buttonStyle(.plain)

                Divider()

                // ── Online toggle ────────────────────────────────────────────
                HStack {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Driver Mode")
                                .font(.subheadline.weight(.medium))
                            Text(isOnline ? "You're online" : "You're offline")
                                .font(.caption)
                                .foregroundStyle(isOnline ? .green : .secondary)
                        }
                    } icon: {
                        Image(systemName: isOnline ? "antenna.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right.slash")
                            .foregroundStyle(isOnline ? .green : .secondary)
                            .frame(width: 24)
                    }
                    Spacer()
                    Toggle("", isOn: $isOnline)
                        .labelsHidden()
                        .tint(.green)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                Divider()
                    .padding(.bottom, 8)

                // ── Menu items ───────────────────────────────────────────────
                Group {
                    menuItem(icon: "car.fill",           title: "Ride History")   { showRideHistory  = true; close() }
                    menuItem(icon: "steeringwheel",      title: "Drive History")  { showDriveHistory = true; close() }
                    menuItem(icon: "map.fill",           title: "Saved Routes")   { showSavedRoutes  = true; close() }
                    menuItem(icon: "gearshape.fill",     title: "Settings")       { showSettings     = true; close() }
                }

                Spacer()

                Divider()

                // ── Sign out ─────────────────────────────────────────────────
                Button {
                    close()
                    Task { await AuthService.shared.signOut(); coordinator.didSignOut() }
                } label: {
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 18)
                }
                .buttonStyle(.plain)
            }
        }
        .sheet(isPresented: $showProfile)      { PlaceholderView(title: "Profile",       icon: "person.circle.fill",   user: user) }
        .sheet(isPresented: $showRideHistory)  { PlaceholderView(title: "Ride History",  icon: "car.fill",             user: user) }
        .sheet(isPresented: $showDriveHistory) { PlaceholderView(title: "Drive History", icon: "steeringwheel",        user: user) }
        .sheet(isPresented: $showSavedRoutes)  { PlaceholderView(title: "Saved Routes",  icon: "map.fill",             user: user) }
        .sheet(isPresented: $showSettings)     { PlaceholderView(title: "Settings",      icon: "gearshape.fill",       user: user) }
    }

    // MARK: - Helpers

    private func close() {
        withAnimation(.spring(duration: 0.3)) { isOpen = false }
    }

    private func menuItem(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .foregroundStyle(.blue)
                    .frame(width: 24)
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Placeholder destination

private struct PlaceholderView: View {
    let title: String
    let icon:  String
    let user:  AppUser

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: icon)
                    .font(.system(size: 52))
                    .foregroundStyle(.blue.opacity(0.7))
                Text("Coming Soon")
                    .font(.title2.bold())
                Text("\(title) will appear here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
