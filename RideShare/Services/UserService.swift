import Foundation
import Amplify

/// CRUD for the User model via AppSync GraphQL.
final class UserService {
    static let shared = UserService()
    private init() {}

    // MARK: - Create

    func createUser(id: String, email: String, name: String, role: UserRole) async throws -> AppUser {
        let document = """
        mutation CreateUser($input: CreateUserInput!) {
            createUser(input: $input) {
                id email name role phone
            }
        }
        """
        let variables: [String: Any] = [
            "input": ["id": id, "email": email, "name": name, "role": role.rawValue]
        ]
        return try await mutate(document: document, variables: variables, decodePath: "createUser")
    }

    // MARK: - Read

    func getUser(id: String) async throws -> AppUser {
        let document = """
        query GetUser($id: ID!) {
            getUser(id: $id) {
                id email name role phone
            }
        }
        """
        return try await query(document: document, variables: ["id": id], decodePath: "getUser")
    }

    // MARK: - Update

    func updateRole(userId: String, role: UserRole) async throws -> AppUser {
        let document = """
        mutation UpdateUser($input: UpdateUserInput!) {
            updateUser(input: $input) {
                id email name role phone
            }
        }
        """
        let variables: [String: Any] = [
            "input": ["id": userId, "role": role.rawValue]
        ]
        return try await mutate(document: document, variables: variables, decodePath: "updateUser")
    }

    // MARK: - Helpers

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
        case .success(let value): return value
        case .failure(let error): throw error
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
        case .success(let value): return value
        case .failure(let error): throw error
        }
    }
}
