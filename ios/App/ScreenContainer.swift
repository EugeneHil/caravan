import CaravanEngine
import SwiftUI

/// Loads one backend screen and hands its tree to the generic renderer.
/// Pull to refresh re-fetches: layout changes ship without an app release.
struct ScreenContainer: View {
    let route: ScreenRoute
    let state: AppState

    @State private var screen: CaravanScreen?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let screen {
                ScrollView {
                    ElementView(screen.body, handler: state)
                }
                .navigationTitle(screen.title)
                .navigationBarTitleDisplayMode(.inline)
            } else if let errorText {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("Cannot reach the backend")
                        .font(.headline)
                    Text(errorText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        Task { await load() }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .task { await load() }
        .refreshable { await load(showError: true) }
    }

    private func load(showError: Bool = false) async {
        do {
            screen = try await state.load(route)
            errorText = nil
        } catch {
            if screen == nil || showError {
                errorText = error.localizedDescription
            }
        }
    }
}
