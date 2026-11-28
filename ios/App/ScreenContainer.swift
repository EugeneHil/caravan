import CaravanEngine
import SwiftUI

/// Loads one backend screen and hands its tree to the generic renderer.
/// Pull to refresh re-fetches: layout changes ship without an app release.
struct ScreenContainer: View {
    let route: ScreenRoute
    let state: AppState

    @State private var screen: CaravanScreen?
    @State private var errorText: String?
    @State private var refreshFailed = false

    var body: some View {
        Group {
            if let screen {
                ScrollView {
                    ElementView(screen.body, handler: state)
                }
                .overlay(alignment: .top) {
                    if refreshFailed {
                        refreshFailureBanner
                    }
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
                    .tint(CaravanTheme.buttonFill)
                }
                .padding()
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CaravanTheme.background.ignoresSafeArea())
        .toolbarBackground(CaravanTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .task { await load() }
        .refreshable {
            await load(showError: true)
        }
    }

    private var refreshFailureBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.arrow.circlepath")
            Text("Refresh failed — check the backend")
        }
        .font(.caption.bold())
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(CaravanTheme.danger.opacity(0.9)))
        .padding(.top, 4)
        .transition(.opacity)
    }

    private func load(showError: Bool = false) async {
        do {
            screen = try await state.load(route)
            errorText = nil
            refreshFailed = false
        } catch {
            // A loaded screen stays visible; a refresh failure surfaces as a banner.
            if screen == nil {
                errorText = error.localizedDescription
            } else if showError {
                refreshFailed = true
            }
        }
    }
}
