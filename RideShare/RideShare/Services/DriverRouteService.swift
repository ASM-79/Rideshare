import Foundation
import Amplify

/// GraphQL CRUD for DriverRoute. Requires DriverRoute model deployed in AppSync.
final class DriverRouteService {
    static let shared = DriverRouteService()
    private init() {}

    func createRoute(
        driverId: String,
        startTime: Date, endTime: Date,
        startLat: Double, startLng: Double, startAddress: String,
        destLat: Double, destLng: Double, destAddress: String,
        timeFreedomMinutes: Int
    ) async throws -> DriverRoute {
        let document = """
        mutation CreateDriverRoute($input: CreateDriverRouteInput!) {
            createDriverRoute(input: $input) {
                id driverId startTime endTime
                startLat startLng startAddress
                destLat destLng destAddress
                timeFreedomMinutes status
            }
        }
        """
        let iso = ISO8601DateFormatter()
        let variables: [String: Any] = [
            "input": [
                "driverId": driverId,
                "startTime": iso.string(from: startTime),
                "endTime": iso.string(from: endTime),
                "startLat": startLat, "startLng": startLng,
                "startAddress": startAddress,
                "destLat": destLat, "destLng": destLng,
                "destAddress": destAddress,
                "timeFreedomMinutes": timeFreedomMinutes,
                "status": DriverRouteStatus.scheduled.rawValue
            ]
        ]
        return try await mutate(document: document, variables: variables, decodePath: "createDriverRoute")
    }

    func listScheduledRoutes() async throws -> [DriverRoute] {
        let document = """
        query ListDriverRoutes($filter: ModelDriverRouteFilterInput) {
            listDriverRoutes(filter: $filter) {
                items {
                    id driverId startTime endTime
                    startLat startLng startAddress
                    destLat destLng destAddress
                    timeFreedomMinutes status
                }
            }
        }
        """
        let variables: [String: Any] = [
            "filter": ["status": ["eq": DriverRouteStatus.scheduled.rawValue]]
        ]
        let result: RouteConnection = try await query(document: document, variables: variables, decodePath: "listDriverRoutes")
        return result.items
    }

    func listRoutesForDriver(_ driverId: String) async throws -> [DriverRoute] {
        let document = """
        query ListDriverRoutes($filter: ModelDriverRouteFilterInput) {
            listDriverRoutes(filter: $filter) {
                items {
                    id driverId startTime endTime
                    startLat startLng startAddress
                    destLat destLng destAddress
                    timeFreedomMinutes status
                }
            }
        }
        """
        let variables: [String: Any] = [
            "filter": [
                "and": [
                    ["driverId": ["eq": driverId]],
                    ["status": ["eq": DriverRouteStatus.scheduled.rawValue]]
                ]
            ]
        ]
        let result: RouteConnection = try await query(document: document, variables: variables, decodePath: "listDriverRoutes")
        return result.items
    }

    func updateRouteStatus(_ id: String, status: DriverRouteStatus) async throws {
        let document = """
        mutation UpdateDriverRoute($input: UpdateDriverRouteInput!) {
            updateDriverRoute(input: $input) { id status }
        }
        """
        let variables: [String: Any] = ["input": ["id": id, "status": status.rawValue]]
        let _: DriverRoute = try await mutate(document: document, variables: variables, decodePath: "updateDriverRoute")
    }

    // MARK: - Helpers

    private func query<T: Decodable>(document: String, variables: [String: Any], decodePath: String) async throws -> T {
        let request = GraphQLRequest<T>(document: document, variables: variables, responseType: T.self, decodePath: decodePath)
        let result = try await Amplify.API.query(request: request)
        switch result {
        case .success(let v): return v
        case .failure(let e): throw e
        }
    }

    private func mutate<T: Decodable>(document: String, variables: [String: Any], decodePath: String) async throws -> T {
        let request = GraphQLRequest<T>(document: document, variables: variables, responseType: T.self, decodePath: decodePath)
        let result = try await Amplify.API.mutate(request: request)
        switch result {
        case .success(let v): return v
        case .failure(let e): throw e
        }
    }
}

private struct RouteConnection: Decodable {
    let items: [DriverRoute]
}
