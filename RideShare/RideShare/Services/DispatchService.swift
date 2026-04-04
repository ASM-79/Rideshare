import Foundation

// MARK: - Protocol

/// Decouples dispatch strategy from UI. Swap mock → Lambda with zero view changes.
protocol DispatchService {
    /// Given a ride request, assigns the best available driver and returns a Ride.
    func dispatch(request: RideRequest) async throws -> Ride
}

// MARK: - Mock

/// Client-side mock for development. Simulates a 1.5 s match delay then returns a fake driver.
final class MockDispatchService: DispatchService {
    static let shared = MockDispatchService()

    private let fakeDriverId = "mock-driver-001"
    private let fakeETA = 4 // minutes
    private let fakeFare = 12.50

    func dispatch(request: RideRequest) async throws -> Ride {
        // Simulate network round-trip
        try await Task.sleep(for: .milliseconds(1500))

        return Ride(
            id: UUID().uuidString,
            rideRequestId: request.id,
            driverId: fakeDriverId,
            riderId: request.riderId,
            status: .matched,
            driverETA: fakeETA,
            startedAt: nil,
            completedAt: nil,
            fareEstimate: fakeFare
        )
    }
}

// MARK: - Amplify (Lambda-backed)

/// Calls the `dispatchRide` Lambda via Amplify REST API. Replaces MockDispatchService in production.
final class AmplifyDispatchService: DispatchService {
    static let shared = AmplifyDispatchService()

    func dispatch(request: RideRequest) async throws -> Ride {
        // 1. Call dispatchRide Lambda
        let response = try await callDispatchLambda(requestId: request.id,
                                                    lat: request.originLat,
                                                    lng: request.originLng)
        guard response.matched, let rideId = response.rideId else {
            throw DispatchError.noDriverAvailable
        }

        // 2. Fetch the created Ride from AppSync
        return try await RideService.shared.getRide(rideId)
    }

    // MARK: - Private

    private func callDispatchLambda(requestId: String, lat: Double, lng: Double) async throws -> LambdaResponse {
        // Amplify Gen 2: invoke via REST endpoint added to backend, or API Gateway wired to Lambda.
        // For now, encode as a direct AppSync mutation that the Lambda processes.
        // Replace with Amplify.API.post(...) when the REST endpoint is configured.
        throw DispatchError.notConfigured
    }
}

// MARK: - Route-Match (real matching against scheduled DriverRoutes)

final class RouteMatchDispatchService: DispatchService {
    static let shared = RouteMatchDispatchService()

    func dispatch(request: RideRequest) async throws -> Ride {
        let routes  = try await DriverRouteService.shared.listScheduledRoutes()
        let matches = MatchingService.match(request: request, against: routes)

        guard let best = matches.first else {
            throw DispatchError.noDriverAvailable
        }

        let eta  = Int(MatchingService.haversineKm(from: best.startCoordinate, to: request.originCoordinate) * 60 / 50)
        let km   = MatchingService.haversineKm(from: request.originCoordinate, to: request.destCoordinate)
        let fare = max(5.0, km * 1.80)

        return try await RideService.shared.createRide(
            rideRequestId: request.id,
            driverId:      best.driverId,
            riderId:       request.riderId,
            driverETA:     max(1, eta),
            fareEstimate:  fare
        )
    }
}

// MARK: - Errors

enum DispatchError: LocalizedError {
    case noDriverAvailable
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .noDriverAvailable: return "No drivers available nearby."
        case .notConfigured:     return "Dispatch backend not configured yet."
        }
    }
}

private struct LambdaResponse: Decodable {
    let matched: Bool
    let rideId: String?
    let message: String
}
