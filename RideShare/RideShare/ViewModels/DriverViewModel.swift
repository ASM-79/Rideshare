import Foundation
import CoreLocation

/// Drives the driver's flow: go online → receive requests → advance ride state.
@Observable
final class DriverViewModel {
    // MARK: - State

    var isOnline = false
    var pendingRequest: RideRequest?
    var activeRide: Ride?
    var driverProfile: DriverProfile?
    var isLoading = false
    var errorMessage: String?
    var scheduledRoutes: [DriverRoute] = []

    private let rideService: RideService
    private let locationService: LocationService

    private var requestSubscriptionTask: Task<Void, Never>?
    private var rideSubscriptionTask: Task<Void, Never>?

    init(rideService: RideService = .shared, locationService: LocationService = LocationService()) {
        self.rideService = rideService
        self.locationService = locationService
    }

    func loadScheduledRoutes(driverId: String) async {
        let all = (try? await DriverRouteService.shared.listRoutesForDriver(driverId)) ?? []
        let now = Date()
        var active: [DriverRoute] = []
        var expired: [DriverRoute] = []
        for route in all {
            if route.endTime > now { active.append(route) } else { expired.append(route) }
        }
        scheduledRoutes = active
        await withTaskGroup(of: Void.self) { group in
            for route in expired {
                group.addTask {
                    try? await DriverRouteService.shared.updateRouteStatus(route.id, status: .completed)
                }
            }
        }
    }

    func addScheduledRoute(_ route: DriverRoute) {
        scheduledRoutes.append(route)
    }

    func removeRoute(_ route: DriverRoute) {
        scheduledRoutes.removeAll { $0.id == route.id }
        Task {
            try? await DriverRouteService.shared.updateRouteStatus(route.id, status: .cancelled)
        }
    }

    // MARK: - Online / Offline

    func goOnline(driverId: String) {
        isOnline = true
        locationService.requestPermission()
        locationService.startUpdating()
        locationService.startPublishingLocation(driverId: driverId)
        listenForRideRequests(driverId: driverId)
    }

    func goOffline() {
        isOnline = false
        locationService.stopPublishingLocation()
        locationService.stopUpdating()
        requestSubscriptionTask?.cancel()
        rideSubscriptionTask?.cancel()
        requestSubscriptionTask = nil
        rideSubscriptionTask = nil
    }

    // MARK: - Incoming Requests

    private func listenForRideRequests(driverId: String) {
        requestSubscriptionTask?.cancel()
        requestSubscriptionTask = Task {
            let stream = rideService.subscribeToNewRideRequests()
            do {
                for try await request in stream {
                    // Only surface REQUESTED status (ignore MATCHED/CANCELLED duplicates)
                    if request.status == .requested,
                       scheduledRoutes.isEmpty || !MatchingService.match(request: request, against: scheduledRoutes).isEmpty {
                        pendingRequest = request
                    }
                }
            } catch {
                print("[DriverVM] Request subscription ended: \(error)")
            }
        }
    }

    func acceptRide(driverId: String) async {
        guard let request = pendingRequest else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let ride = try await rideService.createRide(
                rideRequestId: request.id,
                driverId: driverId,
                riderId: request.riderId,
                driverETA: estimatedETA(to: request.originCoordinate),
                fareEstimate: estimateFare(request: request)
            )
            activeRide = ride
            pendingRequest = nil

            try await rideService.updateRideRequestStatus(request.id, status: .matched)
            listenForRideUpdates(driverId: driverId)

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func declineRide() {
        pendingRequest = nil
    }

    // MARK: - Ride State Transitions

    func advanceRideStatus() async {
        guard let ride = activeRide, let next = ride.status.next else { return }
        do {
            try await rideService.updateRideStatus(ride.id, status: next)
            var updated = ride
            updated = Ride(
                id: ride.id,
                rideRequestId: ride.rideRequestId,
                driverId: ride.driverId,
                riderId: ride.riderId,
                status: next,
                driverETA: ride.driverETA,
                startedAt: next == .inProgress ? Date() : ride.startedAt,
                completedAt: next == .completed ? Date() : ride.completedAt,
                fareEstimate: ride.fareEstimate
            )
            activeRide = updated
            if next == .completed { finishRide() }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Private

    private func listenForRideUpdates(driverId: String) {
        rideSubscriptionTask?.cancel()
        rideSubscriptionTask = Task {
            let stream = rideService.subscribeToDriverRideUpdates(driverId: driverId)
            do {
                for try await updated in stream {
                    activeRide = updated
                }
            } catch {
                print("[DriverVM] Ride subscription ended: \(error)")
            }
        }
    }

    private func finishRide() {
        activeRide = nil
    }

    private func estimatedETA(to coordinate: CLLocationCoordinate2D?) -> Int {
        // Simple mock — real implementation uses MapKit routing
        return 4
    }

    private func estimateFare(request: RideRequest) -> Double {
        // Rough fare based on straight-line distance
        let origin = request.originCoordinate
        let dest   = request.destCoordinate
        let dLat = dest.latitude  - origin.latitude
        let dLng = dest.longitude - origin.longitude
        let km = sqrt(dLat * dLat + dLng * dLng) * 111.0
        return max(5.0, km * 1.80)
    }
}
