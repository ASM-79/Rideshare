import Foundation
import CoreLocation

/// Drives the rider's request flow: create request → dispatch → track matched ride.
@Observable
final class RideRequestViewModel {
    // MARK: - Input

    var originAddress = ""
    var destAddress = ""
    var originCoordinate: CLLocationCoordinate2D?
    var destCoordinate: CLLocationCoordinate2D?

    // MARK: - State

    var isLoading = false
    var errorMessage: String?
    var currentRequest: RideRequest?
    var activeRide: Ride?

    private let rideService: RideService
    private let dispatchService: DispatchService

    private var subscriptionTask: Task<Void, Never>?

    init(
        rideService: RideService = .shared,
        dispatchService: DispatchService = RouteMatchDispatchService.shared
    ) {
        self.rideService = rideService
        self.dispatchService = dispatchService
    }

    // MARK: - Request a Ride

    func requestRide(riderId: String) async {
        guard let origin = originCoordinate, let dest = destCoordinate else {
            errorMessage = "Set pickup and destination."
            return
        }
        guard !originAddress.isEmpty, !destAddress.isEmpty else {
            errorMessage = "Address fields are empty."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            // 1. Create RideRequest in AppSync
            let request = try await rideService.createRideRequest(
                riderId: riderId,
                originLat: origin.latitude, originLng: origin.longitude,
                originAddress: originAddress,
                destLat: dest.latitude, destLng: dest.longitude,
                destAddress: destAddress
            )
            currentRequest = request

            // 2. Dispatch (mock or real Lambda)
            let ride = try await dispatchService.dispatch(request: request)
            activeRide = ride

            // 3. Update request status
            try await rideService.updateRideRequestStatus(request.id, status: .matched)

            // 4. Subscribe to live ride updates
            startRideSubscription(riderId: riderId)

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Subscriptions

    private func startRideSubscription(riderId: String) {
        subscriptionTask?.cancel()
        subscriptionTask = Task {
            let stream = rideService.subscribeToRideUpdates(riderId: riderId)
            do {
                for try await updatedRide in stream {
                    activeRide = updatedRide
                }
            } catch {
                // Subscription ended — non-fatal, rider can still see last state
                print("[RideRequestVM] Subscription ended: \(error)")
            }
        }
    }

    // MARK: - Cancel

    func cancelRide() async {
        guard let request = currentRequest else { return }
        try? await rideService.updateRideRequestStatus(request.id, status: .cancelled)
        if let ride = activeRide {
            try? await rideService.updateRideStatus(ride.id, status: .cancelled)
        }
        reset()
    }

    func reset() {
        subscriptionTask?.cancel()
        subscriptionTask = nil
        currentRequest = nil
        activeRide = nil
        originAddress = ""
        destAddress = ""
        originCoordinate = nil
        destCoordinate = nil
    }
}
