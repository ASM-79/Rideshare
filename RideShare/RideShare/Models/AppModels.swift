import Foundation
import CoreLocation

// MARK: - Enums

enum UserRole: String, Codable, Hashable {
    case rider = "RIDER"
    case driver = "DRIVER"
}

enum RequestStatus: String, Codable, Hashable {
    case requested = "REQUESTED"
    case matched = "MATCHED"
    case cancelled = "CANCELLED"
}

/// Full ride lifecycle. RideRequest handles REQUESTED; Ride takes over at MATCHED.
enum RideStatus: String, Codable, Hashable {
    case matched = "MATCHED"
    case driverEnRoute = "DRIVER_EN_ROUTE"
    case inProgress = "IN_PROGRESS"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"

    var displayName: String {
        switch self {
        case .matched:      return "Driver Matched"
        case .driverEnRoute: return "Driver En Route"
        case .inProgress:   return "Trip In Progress"
        case .completed:    return "Completed"
        case .cancelled:    return "Cancelled"
        }
    }

    /// Next valid state in the state machine. nil = terminal state.
    var next: RideStatus? {
        switch self {
        case .matched:      return .driverEnRoute
        case .driverEnRoute: return .inProgress
        case .inProgress:   return .completed
        case .completed, .cancelled: return nil
        }
    }
}

// MARK: - Domain Models

struct AppUser: Identifiable, Codable, Hashable {
    let id: String
    let email: String
    let name: String
    let role: UserRole
    let phone: String?
}

struct DriverProfile: Identifiable, Codable, Hashable {
    let id: String
    let userId: String
    var isOnline: Bool
    let vehicleMake: String
    let vehicleModel: String
    let vehiclePlate: String
    var rating: Double?
    var totalRides: Int?

    var vehicleDescription: String {
        "\(vehicleMake) \(vehicleModel) · \(vehiclePlate)"
    }
}

struct RideRequest: Identifiable, Codable, Hashable {
    let id: String
    let riderId: String
    let originLat: Double
    let originLng: Double
    let originAddress: String
    let destLat: Double
    let destLng: Double
    let destAddress: String
    var status: RequestStatus

    var originCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: originLat, longitude: originLng)
    }
    var destCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: destLat, longitude: destLng)
    }
}

struct Ride: Identifiable, Codable, Hashable {
    let id: String
    let rideRequestId: String
    let driverId: String
    let riderId: String
    var status: RideStatus
    var driverETA: Int?      // minutes
    var startedAt: Date?
    var completedAt: Date?
    var fareEstimate: Double?
}

struct DriverLocation: Identifiable, Codable, Hashable {
    let id: String
    let driverId: String
    let lat: Double
    let lng: Double
    let heading: Double?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

enum DriverRouteStatus: String, Codable, Hashable {
    case scheduled = "SCHEDULED"
    case active    = "ACTIVE"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"
}

struct DriverRoute: Identifiable, Codable, Hashable {
    let id: String
    let driverId: String
    let startTime: Date
    let endTime: Date
    let startLat: Double
    let startLng: Double
    let startAddress: String
    let destLat: Double
    let destLng: Double
    let destAddress: String
    let timeFreedomMinutes: Int
    var status: DriverRouteStatus

    var startCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: startLat, longitude: startLng)
    }
    var destCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: destLat, longitude: destLng)
    }
}
