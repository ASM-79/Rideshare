import SwiftUI
import MapKit

/// Full-screen active trip view: map on top, status panel below.
struct ActiveTripView: View {
    let ride: Ride
    let pickup:          CLLocationCoordinate2D?
    let dropoff:         CLLocationCoordinate2D?
    let driverAnnotation: DriverAnnotation?
    let onCancel: () -> Void

    @State private var route: MKRoute?

    var body: some View {
        VStack(spacing: 0) {
            // ── Map ─────────────────────────────────────────────────────────
            RideMapView(
                pickup:           pickup,
                dropoff:          dropoff,
                driverAnnotation: driverAnnotation,
                route:            route
            )
            .ignoresSafeArea(edges: .top)
            .frame(maxWidth: .infinity)
            .frame(height: UIScreen.main.bounds.height * 0.52)

            // ── Status panel ─────────────────────────────────────────────────
            VStack(spacing: 0) {
                statusBar
                Divider()
                rideInfo
                if ride.status == .matched {
                    cancelButton
                }
            }
            .background(.regularMaterial)
        }
        .task(id: routeKey) { await fetchRoute() }
    }

    // MARK: - Route fetching

    /// Recalculates whenever the driver moves or status changes.
    private var routeKey: String {
        let dLat = driverAnnotation?.coordinate.latitude ?? 0
        let dLng = driverAnnotation?.coordinate.longitude ?? 0
        return "\(ride.status.rawValue)-\(dLat)-\(dLng)"
    }

    private func fetchRoute() async {
        // During driverEnRoute: draw driver → pickup.
        // Otherwise: draw pickup → dropoff.
        let origin: CLLocationCoordinate2D?
        let destination: CLLocationCoordinate2D?

        if ride.status == .driverEnRoute, let driverCoord = driverAnnotation?.coordinate {
            origin      = driverCoord
            destination = pickup
        } else {
            origin      = pickup
            destination = dropoff
        }

        guard let from = origin, let to = destination else { return }

        let request = MKDirections.Request()
        request.source      = MKMapItem(placemark: MKPlacemark(coordinate: from))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: to))
        request.transportType = .automobile

        route = try? await MKDirections(request: request).calculate().routes.first
    }

    // MARK: - Status bar

    private var statusBar: some View {
        HStack(spacing: 12) {
            statusIcon
            VStack(alignment: .leading, spacing: 2) {
                Text(ride.status.displayName)
                    .font(.headline)
                if let eta = ride.driverETA, ride.status == .driverEnRoute {
                    Text("ETA ~\(eta) min")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            progressSteps
        }
        .padding()
    }

    private var statusIcon: some View {
        ZStack {
            Circle()
                .fill(statusColor.opacity(0.15))
                .frame(width: 44, height: 44)
            Image(systemName: statusSymbol)
                .foregroundStyle(statusColor)
                .font(.system(size: 20))
        }
    }

    // MARK: - Progress steps

    private var progressSteps: some View {
        HStack(spacing: 4) {
            ForEach(progressStatuses, id: \.self) { s in
                RoundedRectangle(cornerRadius: 2)
                    .fill(stepColor(for: s))
                    .frame(width: 20, height: 4)
            }
        }
    }

    private let progressStatuses: [RideStatus] = [.matched, .driverEnRoute, .inProgress, .completed]

    private func stepColor(for step: RideStatus) -> Color {
        let order: [RideStatus] = [.matched, .driverEnRoute, .inProgress, .completed]
        guard let current = order.firstIndex(of: ride.status),
              let target  = order.firstIndex(of: step) else { return .gray.opacity(0.3) }
        return target <= current ? .blue : .gray.opacity(0.3)
    }

    // MARK: - Ride info

    private var rideInfo: some View {
        HStack {
            if let fare = ride.fareEstimate {
                Label(String(format: "$%.2f", fare), systemImage: "dollarsign.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("Ride ID: …\(ride.id.suffix(6))")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    // MARK: - Cancel button

    private var cancelButton: some View {
        Button(action: onCancel) {
            Text("Cancel Ride")
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.secondarySystemBackground))
                .foregroundStyle(.red)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding([.horizontal, .bottom])
    }

    // MARK: - Status display helpers

    private var statusColor: Color {
        switch ride.status {
        case .matched:       return .orange
        case .driverEnRoute: return .blue
        case .inProgress:    return .green
        case .completed:     return .green
        case .cancelled:     return .red
        }
    }

    private var statusSymbol: String {
        switch ride.status {
        case .matched:       return "clock.fill"
        case .driverEnRoute: return "car.fill"
        case .inProgress:    return "arrow.right.circle.fill"
        case .completed:     return "checkmark.circle.fill"
        case .cancelled:     return "xmark.circle.fill"
        }
    }
}

#Preview("Driver En Route") {
    let ride = Ride(
        id: "ride-1", rideRequestId: "req-1",
        driverId: "driver-1", riderId: "rider-1",
        status: .driverEnRoute, driverETA: 4,
        fareEstimate: 12.50
    )
    ActiveTripView(
        ride: ride,
        pickup:  CLLocationCoordinate2D(latitude: 40.7527, longitude: -73.9772),
        dropoff: CLLocationCoordinate2D(latitude: 40.7580, longitude: -73.9855),
        driverAnnotation: DriverAnnotation(
            id: "driver-1",
            coordinate: CLLocationCoordinate2D(latitude: 40.7488, longitude: -73.9856),
            heading: 45
        ),
        onCancel: {}
    )
}

#Preview("In Progress") {
    let ride = Ride(
        id: "ride-2", rideRequestId: "req-2",
        driverId: "driver-1", riderId: "rider-1",
        status: .inProgress, driverETA: nil,
        fareEstimate: 18.75
    )
    ActiveTripView(
        ride: ride,
        pickup:  CLLocationCoordinate2D(latitude: 40.7527, longitude: -73.9772),
        dropoff: CLLocationCoordinate2D(latitude: 40.7580, longitude: -73.9855),
        driverAnnotation: nil,
        onCancel: {}
    )
}
