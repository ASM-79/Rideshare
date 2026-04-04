import Foundation
import CoreLocation
import Combine

/// Wraps CoreLocation. Publishes the driver's real-time GPS position.
/// Designed for replacement with H3 geospatial indexing post-MVP.
@Observable
final class LocationService: NSObject {
    // Published state
    var currentLocation: CLLocation?
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var locationError: String?

    private let manager = CLLocationManager()

    // Periodic publishing for driver location updates
    private var publishTask: Task<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 10 // metres before next update
    }

    // MARK: - Public

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func startUpdating() {
        manager.startUpdatingLocation()
    }

    func stopUpdating() {
        manager.stopUpdatingLocation()
        publishTask?.cancel()
        publishTask = nil
    }

    /// Starts periodically writing GPS to the backend. Call when driver goes online.
    func startPublishingLocation(driverId: String, interval: TimeInterval = 5) {
        publishTask?.cancel()
        publishTask = Task {
            while !Task.isCancelled {
                if let loc = currentLocation {
                    try? await RideService.shared.upsertDriverLocation(
                        driverId: driverId,
                        lat: loc.coordinate.latitude,
                        lng: loc.coordinate.longitude,
                        heading: loc.course >= 0 ? loc.course : nil
                    )
                }
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }

    func stopPublishingLocation() {
        publishTask?.cancel()
        publishTask = nil
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.last
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationError = error.localizedDescription
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }
}
