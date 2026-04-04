import Foundation
import CoreLocation

@Observable
final class ScheduleRouteViewModel {
    var startAddress    = ""
    var destAddress     = ""
    var startCoordinate: CLLocationCoordinate2D?
    var destCoordinate:  CLLocationCoordinate2D?
    var startTime       = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date()
    var endTime         = Calendar.current.date(byAdding: .hour, value: 3, to: Date()) ?? Date()
    var timeFreedomMinutes = 15

    var isLoading    = false
    var errorMessage: String?

    var canSchedule: Bool {
        startCoordinate != nil && destCoordinate != nil && endTime > startTime
    }

    func schedule(driverId: String) async -> DriverRoute? {
        guard let origin = startCoordinate, let dest = destCoordinate else {
            errorMessage = "Set start and destination."
            return nil
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            return try await DriverRouteService.shared.createRoute(
                driverId: driverId,
                startTime: startTime, endTime: endTime,
                startLat: origin.latitude, startLng: origin.longitude,
                startAddress: startAddress,
                destLat: dest.latitude, destLng: dest.longitude,
                destAddress: destAddress,
                timeFreedomMinutes: timeFreedomMinutes
            )
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }
}
