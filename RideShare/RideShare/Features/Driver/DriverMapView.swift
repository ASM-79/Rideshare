import SwiftUI
import MapKit

struct DriverMapView: View {
    let user: AppUser
    let coordinator: AppCoordinator

    @State private var vm = DriverViewModel()
    @State private var route: MKRoute?
    @State private var showScheduleSheet = false
    @State private var scheduleVM = ScheduleRouteViewModel()
    @AppStorage("driverOnlinePreference") private var autoGoOnline = false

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
        .task {
            await vm.loadScheduledRoutes(driverId: user.id)
            if autoGoOnline && !vm.scheduledRoutes.isEmpty && !vm.isOnline {
                vm.goOnline(driverId: user.id)
            }
        }
        .sheet(isPresented: $showScheduleSheet) {
            ScheduleRouteView(vm: scheduleVM, driverId: user.id) { route in
                vm.addScheduledRoute(route)
                scheduleVM = ScheduleRouteViewModel()
                showScheduleSheet = false
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    vm.goOffline()
                    coordinator.goHome(user: user)
                } label: {
                    Image(systemName: "house.fill")
                }
            }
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
                    Text(vm.isOnline ? "Online · Waiting for requests" : "Offline")
                        .font(.subheadline)
                        .foregroundStyle(vm.isOnline ? .green : .secondary)
                }
                Spacer()
                if !vm.scheduledRoutes.isEmpty {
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

            if vm.scheduledRoutes.isEmpty {
                Text("No routes scheduled. Add one to start accepting rides.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(spacing: 8) {
                    ForEach(vm.scheduledRoutes) { route in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Label(route.startAddress, systemImage: "circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Label(route.destAddress, systemImage: "mappin.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                HStack(spacing: 4) {
                                    Image(systemName: "clock")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Text("\(route.startTime.formatted(date: .omitted, time: .shortened)) – \(route.endTime.formatted(date: .omitted, time: .shortened))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button {
                                vm.removeRoute(route)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.red.opacity(0.8))
                                    .font(.title3)
                            }
                        }
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            }

            Button {
                showScheduleSheet = true
            } label: {
                Label("Schedule Route", systemImage: "calendar.badge.plus")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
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

#Preview {
    let user = AppUser(id: "preview-driver", email: "driver@preview.com", name: "Jordan Lee", role: .driver, phone: nil)
    NavigationStack {
        DriverMapView(user: user, coordinator: AppCoordinator())
    }
}
