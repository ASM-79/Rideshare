import SwiftUI
import MapKit

struct DriverMapView: View {
    let user: AppUser
    let coordinator: AppCoordinator

    @State private var vm = DriverViewModel()
    @State private var route: MKRoute?

    var body: some View {
        ZStack(alignment: .bottom) {
            // Map — shows driver's own position + active ride pins
            RideMapView(
                pickup:  pickupCoord,
                dropoff: dropoffCoord,
                route:   route
            )
            .ignoresSafeArea()

            // Bottom panel
            VStack(spacing: 0) {
                if let pending = vm.pendingRequest {
                    IncomingRideCard(
                        request: pending,
                        onAccept: { Task { await vm.acceptRide(driverId: user.id) } },
                        onDecline: { vm.declineRide() }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let ride = vm.activeRide {
                    ActiveTripDriverPanel(ride: ride, vm: vm)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    driverStatusPanel
                }
            }
            .animation(.spring(duration: 0.35), value: vm.pendingRequest != nil)
            .animation(.spring(duration: 0.35), value: vm.activeRide != nil)
        }
        .onChange(of: vm.activeRide) { _, ride in
            if let ride {
                fetchRouteToPickup(rideRequestId: ride.rideRequestId)
            } else {
                route = nil
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Sign Out") {
                    vm.goOffline()
                    Task {
                        await AuthService.shared.signOut()
                        coordinator.didSignOut()
                    }
                }
            }
        }
    }

    // MARK: - Sub-views

    private var driverStatusPanel: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hi, \(user.name)")
                        .font(.headline)
                    Text(vm.isOnline ? "Online · Waiting for requests" : "You are offline")
                        .font(.subheadline)
                        .foregroundStyle(vm.isOnline ? .green : .secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { vm.isOnline },
                    set: { online in
                        if online { vm.goOnline(driverId: user.id) }
                        else      { vm.goOffline() }
                    }
                ))
                .labelsHidden()
            }
        }
        .padding()
        .background(.regularMaterial)
    }

    // MARK: - Helpers

    private var pickupCoord: CLLocationCoordinate2D? {
        vm.activeRide.flatMap { _ in vm.pendingRequest?.originCoordinate }
    }

    private var dropoffCoord: CLLocationCoordinate2D? {
        vm.activeRide.flatMap { _ in vm.pendingRequest?.destCoordinate }
    }

    private func fetchRouteToPickup(rideRequestId: String) {
        // We'd fetch the RideRequest to get the origin coordinate
        // Skipped for brevity — DriverViewModel can hold the last accepted request
    }
}

// MARK: - Active Trip Driver Panel

private struct ActiveTripDriverPanel: View {
    let ride: Ride
    let vm: DriverViewModel

    var body: some View {
        VStack(spacing: 12) {
            statusRow
            Divider()
            advanceButton
        }
        .padding()
        .background(.regularMaterial)
    }

    private var statusRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Active Ride")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(ride.status.displayName)
                    .font(.headline)
            }
            Spacer()
            if let eta = ride.driverETA {
                Text("\(eta) min")
                    .font(.subheadline.bold())
                    .foregroundStyle(.blue)
            }
        }
    }

    private var advanceButton: some View {
        let label: String = {
            switch ride.status {
            case .matched:      return "I've Arrived at Pickup"
            case .driverEnRoute: return "Start Trip"
            case .inProgress:   return "Complete Trip"
            default:            return ""
            }
        }()

        return Button {
            Task { await vm.advanceRideStatus() }
        } label: {
            Text(label)
                .frame(maxWidth: .infinity)
                .padding()
                .background(.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .opacity(ride.status.next == nil ? 0 : 1)
    }
}
