import CoreLocation

/// One-time location fetch + reverse geocode for the rider's pickup field.
/// Uses CLLocationManager.requestLocation() — fires once, not continuously.
/// Completely separate from LocationService, which is the driver's continuous publisher.
final class RiderLocationFetcher: NSObject {

    enum LocationError: LocalizedError {
        case denied
        case failed

        var errorDescription: String? {
            switch self {
            case .denied: return "Location access denied. Enable it in Settings."
            case .failed: return "Could not determine your location."
            }
        }
    }

    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// Requests when-in-use permission if needed, fetches one GPS fix, and reverse-geocodes it.
    func fetch() async throws -> (coordinate: CLLocationCoordinate2D, address: String) {
        let status = manager.authorizationStatus
        guard status != .denied, status != .restricted else {
            throw LocationError.denied
        }

        let location: CLLocation = try await withCheckedThrowingContinuation { cont in
            self.continuation = cont
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            } else {
                // notDetermined — requestLocation() is called from the delegate once granted
                manager.requestWhenInUseAuthorization()
            }
        }

        let placemarks = (try? await CLGeocoder().reverseGeocodeLocation(location)) ?? []
        let address = placemarks.first.map { formatPlacemark($0) } ?? "Current Location"
        return (location.coordinate, address)
    }

    private func formatPlacemark(_ p: CLPlacemark) -> String {
        [p.name, p.locality].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - CLLocationManagerDelegate

extension RiderLocationFetcher: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        continuation?.resume(returning: loc)
        continuation = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        continuation?.resume(throwing: LocationError.failed)
        continuation = nil
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard continuation != nil else { return }
        let status = manager.authorizationStatus
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        } else if status == .denied || status == .restricted {
            continuation?.resume(throwing: LocationError.denied)
            continuation = nil
        }
    }
}
