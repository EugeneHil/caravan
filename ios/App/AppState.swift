import CaravanEngine
import SwiftUI

/// One step in the navigation path: which backend screen and with what params.
struct ScreenRoute: Hashable {
    let id: String
    let params: [String: String]
}

struct SheetPayload: Identifiable {
    let id = UUID()
    let element: CaravanElement
}

/// Implements the engine's action contract with real app behavior:
/// navigation, toasts, sheets, opening URLs, and the `request` round-trip
/// where the backend answers an action with the next action.
@MainActor
final class AppState: ObservableObject, ActionHandling {
    @Published var path: [ScreenRoute] = [] {
        didSet {
            if oldValue != path { requestTask?.cancel() }
        }
    }
    @Published var toast: String?
    @Published var sheet: SheetPayload?

    let client: CaravanAPIClient
    private var requestTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?
    var openURL: (URL) -> Void = { _ in }

    init(baseURL: URL = URL(string: "http://127.0.0.1:8000")!) {
        client = CaravanAPIClient(baseURL: baseURL)
    }

    func load(_ route: ScreenRoute) async throws -> CaravanScreen {
        try await client.screen(route.id, params: route.params)
    }

    func handle(_ action: CaravanAction) {
        switch action.type {
        case "navigate":
            if let screen = action.screen {
                path.append(ScreenRoute(id: screen, params: action.params ?? [:]))
            }
        case "toast":
            showToast(action.text ?? "")
        case "sheet":
            if let element = action.body {
                sheet = SheetPayload(element: element)
            }
        case "openUrl":
            if let urlString = action.url, let url = URL(string: urlString) {
                openURL(url)
            }
        case "request":
            requestTask?.cancel()
            requestTask = Task { await performRequest(action) }
        default:
            showToast("Unknown action: \(action.type)")
        }
    }

    private func performRequest(_ action: CaravanAction) async {
        do {
            let response = try await client.perform(action)
            guard !Task.isCancelled else { return }
            handle(response)
        } catch {
            guard !Task.isCancelled else { return }
            showToast("Backend error")
        }
    }

    private func showToast(_ text: String) {
        toastTask?.cancel()
        toast = text
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            toast = nil
        }
    }
}
