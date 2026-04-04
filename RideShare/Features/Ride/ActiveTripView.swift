import SwiftUI

/// Shown to the rider while a ride is in progress (any status post-REQUESTED).
struct ActiveTripView: View {
    let ride: Ride
    let onCancel: () -> Void

    var body: some View {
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

    // MARK: - Status Bar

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

    // MARK: - Progress Steps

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

    // MARK: - Ride Info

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

    // MARK: - Cancel Button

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

    // MARK: - Status Display Helpers

    private var statusColor: Color {
        switch ride.status {
        case .matched:      return .orange
        case .driverEnRoute: return .blue
        case .inProgress:   return .green
        case .completed:    return .green
        case .cancelled:    return .red
        }
    }

    private var statusSymbol: String {
        switch ride.status {
        case .matched:      return "clock.fill"
        case .driverEnRoute: return "car.fill"
        case .inProgress:   return "arrow.right.circle.fill"
        case .completed:    return "checkmark.circle.fill"
        case .cancelled:    return "xmark.circle.fill"
        }
    }
}
