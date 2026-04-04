import SwiftUI
import MapKit

/// Card shown to a driver when a new REQUESTED ride appears.
struct IncomingRideCard: View {
    let request: RideRequest
    let onAccept: () -> Void
    let onDecline: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "bell.fill")
                    .foregroundStyle(.orange)
                Text("New Ride Request")
                    .font(.headline)
                Spacer()
                distanceBadge
            }
            .padding()

            Divider()

            // Route info
            VStack(alignment: .leading, spacing: 10) {
                routeRow(
                    icon: "circle.fill",
                    iconColor: .green,
                    label: "Pickup",
                    address: request.originAddress
                )
                routeRow(
                    icon: "mappin.circle.fill",
                    iconColor: .red,
                    label: "Dropoff",
                    address: request.destAddress
                )
            }
            .padding(.horizontal)
            .padding(.vertical, 12)

            Divider()

            // Action buttons
            HStack(spacing: 12) {
                Button(action: onDecline) {
                    Text("Decline")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .tint(.primary)

                Button(action: onAccept) {
                    Text("Accept")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.blue)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 12, y: -4)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    // MARK: - Sub-views

    private var distanceBadge: some View {
        let distanceKm = haversineKm(
            lat1: request.originLat, lng1: request.originLng,
            lat2: request.destLat,   lng2: request.destLng
        )
        return Text(String(format: "%.1f km", distanceKm))
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.blue.opacity(0.12))
            .foregroundStyle(.blue)
            .clipShape(Capsule())
    }

    private func routeRow(icon: String, iconColor: Color, label: String, address: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .font(.system(size: 14))
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(address)
                    .font(.subheadline)
            }
        }
    }

    // Quick straight-line distance for display only
    private func haversineKm(lat1: Double, lng1: Double, lat2: Double, lng2: Double) -> Double {
        let R = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLng = (lng2 - lng1) * .pi / 180
        let a = sin(dLat/2) * sin(dLat/2)
            + cos(lat1 * .pi/180) * cos(lat2 * .pi/180)
            * sin(dLng/2) * sin(dLng/2)
        return R * 2 * atan2(sqrt(a), sqrt(1 - a))
    }
}

#Preview {
    let request = RideRequest(
        id: "req-1",
        riderId: "rider-1",
        originLat: 40.7527, originLng: -73.9772,
        originAddress: "Grand Central Terminal, New York, NY",
        destLat: 40.7580, destLng: -73.9855,
        destAddress: "Times Square, New York, NY",
        status: .requested
    )
    IncomingRideCard(request: request, onAccept: {}, onDecline: {})
        .padding()
}
