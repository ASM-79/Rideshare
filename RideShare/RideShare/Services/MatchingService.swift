import Foundation
import CoreLocation

/// Matches a RideRequest against scheduled DriverRoutes using spatial + temporal checks.
enum MatchingService {

    /// Max km a driver can be off their straight-line route to still pick up a rider.
    static let maxDetourKm: Double = 2.0

    /// Returns matching routes sorted by detour distance (closest first).
    static func match(
        request: RideRequest,
        against routes: [DriverRoute],
        at requestTime: Date = Date()
    ) -> [DriverRoute] {
        let pickup = request.originCoordinate

        return routes
            .filter { route in
                guard route.status == .scheduled else { return false }
                guard route.endTime > requestTime else { return false }

                // Spatial: pickup within maxDetourKm of driver's planned route line
                let detourKm = distanceToSegment(
                    point: pickup,
                    segStart: route.startCoordinate,
                    segEnd: route.destCoordinate
                )
                guard detourKm <= maxDetourKm else { return false }

                // Temporal: estimate when driver passes near the pickup point
                let routeDuration = route.endTime.timeIntervalSince(route.startTime)
                guard routeDuration > 0 else { return false }

                let totalDist = haversineKm(from: route.startCoordinate, to: route.destCoordinate)
                let distToPickup = haversineKm(from: route.startCoordinate, to: pickup)
                let fraction = totalDist > 0 ? min(distToPickup / totalDist, 1.0) : 0.0
                let etaAtPickup = route.startTime.addingTimeInterval(routeDuration * fraction)

                let freedomSecs = TimeInterval(route.timeFreedomMinutes * 60)
                return requestTime >= etaAtPickup.addingTimeInterval(-freedomSecs)
                    && requestTime <= etaAtPickup.addingTimeInterval(freedomSecs)
            }
            .sorted { a, b in
                distanceToSegment(point: pickup, segStart: a.startCoordinate, segEnd: a.destCoordinate) <
                distanceToSegment(point: pickup, segStart: b.startCoordinate, segEnd: b.destCoordinate)
            }
    }

    // MARK: - Geometry

    /// Perpendicular distance (km) from a point to a line segment.
    static func distanceToSegment(
        point: CLLocationCoordinate2D,
        segStart: CLLocationCoordinate2D,
        segEnd: CLLocationCoordinate2D
    ) -> Double {
        let dx = segEnd.longitude - segStart.longitude
        let dy = segEnd.latitude  - segStart.latitude
        let lenSq = dx * dx + dy * dy

        guard lenSq > 0 else {
            return haversineKm(from: point, to: segStart)
        }

        let px = point.longitude - segStart.longitude
        let py = point.latitude  - segStart.latitude
        let t  = max(0, min(1, (px * dx + py * dy) / lenSq))

        let closest = CLLocationCoordinate2D(
            latitude:  segStart.latitude  + t * dy,
            longitude: segStart.longitude + t * dx
        )
        return haversineKm(from: point, to: closest)
    }

    static func haversineKm(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> Double {
        CLLocation(latitude: a.latitude, longitude: a.longitude)
            .distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude)) / 1000.0
    }
}
