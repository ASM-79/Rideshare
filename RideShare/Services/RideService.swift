import Foundation
import Amplify

/// GraphQL operations for RideRequest, Ride, and DriverLocation.
/// Subscriptions are exposed as AsyncThrowingStream for clean consumption in ViewModels.
final class RideService {
    static let shared = RideService()
    private init() {}

    // MARK: - RideRequest

    func createRideRequest(
        riderId: String,
        originLat: Double, originLng: Double, originAddress: String,
        destLat: Double, destLng: Double, destAddress: String
    ) async throws -> RideRequest {
        let document = """
        mutation CreateRideRequest($input: CreateRideRequestInput!) {
            createRideRequest(input: $input) {
                id riderId originLat originLng originAddress
                destLat destLng destAddress status
            }
        }
        """
        let variables: [String: Any] = [
            "input": [
                "riderId": riderId,
                "originLat": originLat, "originLng": originLng,
                "originAddress": originAddress,
                "destLat": destLat, "destLng": destLng,
                "destAddress": destAddress,
                "status": RequestStatus.requested.rawValue
            ]
        ]
        return try await mutate(document: document, variables: variables, decodePath: "createRideRequest")
    }

    func updateRideRequestStatus(_ id: String, status: RequestStatus) async throws {
        let document = """
        mutation UpdateRideRequest($input: UpdateRideRequestInput!) {
            updateRideRequest(input: $input) { id status }
        }
        """
        let variables: [String: Any] = ["input": ["id": id, "status": status.rawValue]]
        let _: RideRequest = try await mutate(document: document, variables: variables, decodePath: "updateRideRequest")
    }

    func listOpenRideRequests() async throws -> [RideRequest] {
        let document = """
        query ListRideRequests($filter: ModelRideRequestFilterInput) {
            listRideRequests(filter: $filter) {
                items {
                    id riderId originLat originLng originAddress
                    destLat destLng destAddress status
                }
            }
        }
        """
        let variables: [String: Any] = [
            "filter": ["status": ["eq": RequestStatus.requested.rawValue]]
        ]
        let result: RideRequestConnection = try await query(
            document: document, variables: variables, decodePath: "listRideRequests"
        )
        return result.items
    }

    // MARK: - Ride

    func createRide(
        rideRequestId: String,
        driverId: String,
        riderId: String,
        driverETA: Int,
        fareEstimate: Double
    ) async throws -> Ride {
        let document = """
        mutation CreateRide($input: CreateRideInput!) {
            createRide(input: $input) {
                id rideRequestId driverId riderId status driverETA fareEstimate
                startedAt completedAt
            }
        }
        """
        let variables: [String: Any] = [
            "input": [
                "rideRequestId": rideRequestId,
                "driverId": driverId,
                "riderId": riderId,
                "status": RideStatus.matched.rawValue,
                "driverETA": driverETA,
                "fareEstimate": fareEstimate
            ]
        ]
        return try await mutate(document: document, variables: variables, decodePath: "createRide")
    }

    func updateRideStatus(_ id: String, status: RideStatus) async throws {
        let document = """
        mutation UpdateRide($input: UpdateRideInput!) {
            updateRide(input: $input) { id status startedAt completedAt }
        }
        """
        var input: [String: Any] = ["id": id, "status": status.rawValue]
        if status == .inProgress  { input["startedAt"]   = ISO8601DateFormatter().string(from: Date()) }
        if status == .completed   { input["completedAt"] = ISO8601DateFormatter().string(from: Date()) }
        let variables: [String: Any] = ["input": input]
        let _: Ride = try await mutate(document: document, variables: variables, decodePath: "updateRide")
    }

    func getRide(_ id: String) async throws -> Ride {
        let document = """
        query GetRide($id: ID!) {
            getRide(id: $id) {
                id rideRequestId driverId riderId status
                driverETA fareEstimate startedAt completedAt
            }
        }
        """
        return try await query(document: document, variables: ["id": id], decodePath: "getRide")
    }

    // MARK: - Subscriptions

    /// Emits Ride updates for a specific rider. Call from RideViewModel.
    func subscribeToRideUpdates(riderId: String) -> AsyncThrowingStream<Ride, Error> {
        let document = """
        subscription OnRideUpdate($riderId: String) {
            onUpdateRide(filter: { riderId: { eq: $riderId } }) {
                id rideRequestId driverId riderId status
                driverETA fareEstimate startedAt completedAt
            }
        }
        """
        return makeSubscriptionStream(
            document: document,
            variables: ["riderId": riderId],
            decodePath: "onUpdateRide"
        )
    }

    /// Emits Ride updates for a specific driver. Call from DriverViewModel.
    func subscribeToDriverRideUpdates(driverId: String) -> AsyncThrowingStream<Ride, Error> {
        let document = """
        subscription OnDriverRideUpdate($driverId: String) {
            onUpdateRide(filter: { driverId: { eq: $driverId } }) {
                id rideRequestId driverId riderId status
                driverETA fareEstimate startedAt completedAt
            }
        }
        """
        return makeSubscriptionStream(
            document: document,
            variables: ["driverId": driverId],
            decodePath: "onUpdateRide"
        )
    }

    /// Emits new REQUESTED ride requests. Call from DriverViewModel.
    func subscribeToNewRideRequests() -> AsyncThrowingStream<RideRequest, Error> {
        let document = """
        subscription OnNewRideRequest {
            onCreateRideRequest {
                id riderId originLat originLng originAddress
                destLat destLng destAddress status
            }
        }
        """
        return makeSubscriptionStream(
            document: document,
            variables: nil,
            decodePath: "onCreateRideRequest"
        )
    }

    /// Emits DriverLocation updates for a matched driver. Call from RiderMapView.
    func subscribeToDriverLocation(driverId: String) -> AsyncThrowingStream<DriverLocation, Error> {
        let document = """
        subscription OnDriverLocationUpdate($driverId: String) {
            onUpdateDriverLocation(filter: { driverId: { eq: $driverId } }) {
                id driverId lat lng heading
            }
        }
        """
        return makeSubscriptionStream(
            document: document,
            variables: ["driverId": driverId],
            decodePath: "onUpdateDriverLocation"
        )
    }

    // MARK: - DriverLocation

    func upsertDriverLocation(driverId: String, lat: Double, lng: Double, heading: Double?) async throws {
        // Try update first; create if not found.
        let createDoc = """
        mutation CreateDriverLocation($input: CreateDriverLocationInput!) {
            createDriverLocation(input: $input) { id driverId lat lng heading }
        }
        """
        var input: [String: Any] = ["driverId": driverId, "lat": lat, "lng": lng]
        if let heading { input["heading"] = heading }
        let variables: [String: Any] = ["input": input]
        let _: DriverLocation = try await mutate(document: createDoc, variables: variables, decodePath: "createDriverLocation")
    }

    func listOnlineDriverLocations() async throws -> [DriverLocation] {
        let document = """
        query ListDriverLocations {
            listDriverLocations {
                items { id driverId lat lng heading }
            }
        }
        """
        let result: DriverLocationConnection = try await query(
            document: document, variables: [:], decodePath: "listDriverLocations"
        )
        return result.items
    }

    // MARK: - Private Helpers

    private func query<T: Decodable>(
        document: String,
        variables: [String: Any],
        decodePath: String
    ) async throws -> T {
        let request = GraphQLRequest<T>(
            document: document,
            variables: variables,
            responseType: T.self,
            decodePath: decodePath
        )
        let result = try await Amplify.API.query(request: request)
        switch result {
        case .success(let v): return v
        case .failure(let e): throw e
        }
    }

    private func mutate<T: Decodable>(
        document: String,
        variables: [String: Any],
        decodePath: String
    ) async throws -> T {
        let request = GraphQLRequest<T>(
            document: document,
            variables: variables,
            responseType: T.self,
            decodePath: decodePath
        )
        let result = try await Amplify.API.mutate(request: request)
        switch result {
        case .success(let v): return v
        case .failure(let e): throw e
        }
    }

    private func makeSubscriptionStream<T: Decodable>(
        document: String,
        variables: [String: Any]?,
        decodePath: String
    ) -> AsyncThrowingStream<T, Error> {
        AsyncThrowingStream { continuation in
            Task {
                let request = GraphQLRequest<T>(
                    document: document,
                    variables: variables,
                    responseType: T.self,
                    decodePath: decodePath
                )
                let subscription = Amplify.API.subscribe(request: request)
                do {
                    for try await event in subscription {
                        switch event {
                        case .data(.success(let value)):
                            continuation.yield(value)
                        case .data(.failure(let error)):
                            continuation.finish(throwing: error)
                        case .connection(.disconnected):
                            continuation.finish()
                        default:
                            break
                        }
                    }
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}

// MARK: - Connection wrappers (AppSync list response shape)

private struct RideRequestConnection: Decodable {
    let items: [RideRequest]
}

private struct DriverLocationConnection: Decodable {
    let items: [DriverLocation]
}
