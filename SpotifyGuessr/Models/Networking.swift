import Foundation

enum NetworkingError: Error, LocalizedError {
    case httpError(statusCode: Int)
    case noContent
    case notAuthenticated

    var errorDescription: String? {
        switch self {
        case .httpError(let statusCode):
            "HTTP error \(statusCode)"
        case .noContent:
            "No content returned"
        case .notAuthenticated:
            "No active Spotify session. Please log in first."
        }
    }
}

// Handles all network requests and JSON decoding.
// It's an actor so Swift knows it's safe to use from multiple threads at once.
// All methods are 'nonisolated static' because they don't store any shared data as each request is independent, so there's nothing to protect with a lock.
actor Networking {
    // request w/o any login token
    nonisolated static func fetch<T: Decodable>(_ url: URL) async throws -> T {
        let request = URLRequest(url: url)
        return try await execute(request)
    }

    // request w/ a Spotify access token attached
    nonisolated static func fetchAuthenticated<T: Decodable>(_ url: URL, token: String) async throws -> T {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await execute(request)
    }

    // does the actual work: sends the request, checks for errors, and turns the JSON into a Swift type
    private nonisolated static func execute<T: Decodable>(_ request: URLRequest) async throws -> T {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let (data, urlResponse) = try await URLSession.shared.data(for: request)

        if let httpResponse = urlResponse as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            throw NetworkingError.httpError(statusCode: httpResponse.statusCode)
        }

        let response = try decoder.decode(T.self, from: data)
        return response
    }
}
