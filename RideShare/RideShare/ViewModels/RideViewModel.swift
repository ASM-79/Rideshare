import Foundation

/// Shared ride state observer. Both rider and driver can hold one of these
/// to track the current ride's lifecycle via real-time subscription.
@Observable
final class RideViewModel {
    var ride: Ride?
    var driverLocation: DriverLocation?
    var isLoading = false
    var errorMessage: String?

    private let rideService: RideService
    private var rideTask: Task<Void, Never>?
    private var locationTask: Task<Void, Never>?

    init(rideService: RideService = .shared) {
        self.rideService = rideService
    }

    deinit {
        stopObserving()
    }

    // MARK: - Rider side

    func observeAsRider(riderId: String) {
        rideTask?.cancel()
        rideTask = Task {
            do {
                for try await updated in rideService.subscribeToRideUpdates(riderId: riderId) {
                    ride = updated
                    if updated.status == .matched || updated.status == .driverEnRoute {
                        observeDriverLocation(driverId: updated.driverId)
                    }
                    if updated.status == .completed || updated.status == .cancelled {
                        stopObservingLocation()
                    }
                }
            } catch {
                print("[RideVM] Ride subscription ended: \(error)")
            }
        }
    }

    // MARK: - Driver location

    func observeDriverLocation(driverId: String) {
        guard locationTask == nil else { return }
        locationTask = Task {
            do {
                for try await loc in rideService.subscribeToDriverLocation(driverId: driverId) {
                    driverLocation = loc
                }
            } catch {
                print("[RideVM] Location subscription ended: \(error)")
            }
        }
    }

    func stopObservingLocation() {
        locationTask?.cancel()
        locationTask = nil
    }

    // MARK: - Clean up

    func stopObserving() {
        rideTask?.cancel()
        locationTask?.cancel()
        rideTask = nil
        locationTask = nil
    }
}
