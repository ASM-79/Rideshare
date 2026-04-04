import SwiftUI
import MapKit
import CoreLocation

struct RiderMapView: View {
    let user: AppUser
    let coordinator: AppCoordinator

    @State private var requestVM = RideRequestViewModel()
    @State private var rideVM    = RideViewModel()
    @State private var showRequestSheet = false
    @State private var route: MKRoute?

    var body: some View {
        ZStack(alignment: .bottom) {
            // Map
            RideMapView(
                pickup:           requestVM.originCoordinate,
                dropoff:          requestVM.destCoordinate,
                driverAnnotation: driverAnnotation,
                route:            route
            )
            .ignoresSafeArea()

            // Bottom panel
            VStack(spacing: 0) {
                if let ride = requestVM.activeRide ?? rideVM.ride {
                    ActiveTripView(
                        ride: ride,
                        onCancel: {
                            Task { await requestVM.cancelRide() }
                        }
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    riderActionPanel
                }
            }
            .animation(.spring(duration: 0.35), value: requestVM.activeRide != nil)
        }
        .onChange(of: coordKey(requestVM.originCoordinate)) { _, _ in fetchRoute() }
        .onChange(of: coordKey(requestVM.destCoordinate))   { _, _ in fetchRoute() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Sign Out") {
                    Task {
                        await AuthService.shared.signOut()
                        coordinator.didSignOut()
                    }
                }
            }
        }
        .sheet(isPresented: $showRequestSheet) {
            RideRequestSheet(vm: requestVM, riderId: user.id) {
                showRequestSheet = false
                Task { await requestVM.requestRide(riderId: user.id) }
            }
        }
    }

    // MARK: - Sub-views

    private var riderActionPanel: some View {
        VStack(spacing: 12) {
            Text("Hi, \(user.name)!")
                .font(.title3.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                showRequestSheet = true
            } label: {
                Label("Where to?", systemImage: "magnifyingglass")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding()
        .background(.regularMaterial)
    }

    private var driverAnnotation: DriverAnnotation? {
        guard let loc = rideVM.driverLocation,
              let ride = requestVM.activeRide else { return nil }
        return DriverAnnotation(
            id: ride.driverId,
            coordinate: loc.coordinate,
            heading: loc.heading ?? 0
        )
    }

    // MARK: - Helpers

    private func coordKey(_ coord: CLLocationCoordinate2D?) -> String {
        guard let coord else { return "" }
        return "\(coord.latitude),\(coord.longitude)"
    }

    // MARK: - Route

    private func fetchRoute() {
        guard let origin = requestVM.originCoordinate,
              let dest   = requestVM.destCoordinate else { return }
        Task {
            let request = MKDirections.Request()
            request.source      = MKMapItem(location: CLLocation(latitude: origin.latitude, longitude: origin.longitude), address: nil)
            request.destination = MKMapItem(location: CLLocation(latitude: dest.latitude, longitude: dest.longitude), address: nil)
            request.transportType = .automobile
            let directions = MKDirections(request: request)
            if let response = try? await directions.calculate() {
                route = response.routes.first
            }
        }
    }
}
