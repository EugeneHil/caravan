import Foundation

public enum CaravanAPIError: Error {
    case http(Int)
    case decoding
    case invalidResponse
}

/// Talks to the Caravan backend: fetches screen trees, posts client actions.
public struct CaravanAPIClient {
    let baseURL: URL

    public init(baseURL: URL) {
        self.baseURL = baseURL
    }

    public func screen(_ id: String, params: [String: String] = [:]) async throws -> CaravanScreen {
        let (data, response) = try await URLSession.shared.data(from: screenURL(base: baseURL, id: id, params: params))
        guard let http = response as? HTTPURLResponse else { throw CaravanAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw CaravanAPIError.http(http.statusCode) }
        guard let result = try? JSONDecoder().decode(CaravanScreen.self, from: data) else {
            throw CaravanAPIError.decoding
        }
        return result
    }

    /// Sends the action's payload to the backend; the response is the next
    /// action to perform (a toast, a sheet with a tree, ...).
    public func perform(_ action: CaravanAction) async throws -> CaravanAction {
        var request = URLRequest(url: baseURL.appendingPathComponent("actions"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(action.payload ?? [:])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw CaravanAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw CaravanAPIError.http(http.statusCode) }
        guard let result = try? JSONDecoder().decode(CaravanAction.self, from: data) else {
            throw CaravanAPIError.decoding
        }
        return result
    }
}

/// Builds `/screens/{id}?<params>` with percent-encoded query values.
public func screenURL(base: URL, id: String, params: [String: String]) -> URL {
    var components = URLComponents(
        url: base.appendingPathComponent("screens/\(id)"),
        resolvingAgainstBaseURL: false
    )!
    if !params.isEmpty {
        components.queryItems = params
            .sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }
    }
    return components.url!
}
