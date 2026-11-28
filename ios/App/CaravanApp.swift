import CaravanEngine
import SwiftUI

@main
struct CaravanApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView(state: state)
        }
    }
}

private struct RootView: View {
    @ObservedObject var state: AppState
    @Environment(\.openURL) private var environmentOpenURL

    var body: some View {
        NavigationStack(path: $state.path) {
            ScreenContainer(route: ScreenRoute(id: "feed", params: [:]), state: state)
                .navigationDestination(for: ScreenRoute.self) { route in
                    ScreenContainer(route: route, state: state)
                }
        }
        .onAppear { state.openURL = { environmentOpenURL($0) } }
        .overlay(alignment: .bottom) { toastOverlay }
        .animation(.easeInOut(duration: 0.2), value: state.toast)
        .sheet(item: $state.sheet) { payload in
            NavigationStack {
                ScrollView {
                    ElementView(payload.element, handler: state)
                        .padding()
                }
                .background(CaravanTheme.background.ignoresSafeArea())
                .toolbarBackground(CaravanTheme.background, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
            }
        }
        .tint(CaravanTheme.accent)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var toastOverlay: some View {
        if let toast = state.toast {
            Text(toast)
                .font(.footnote.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Capsule().fill(Color.black.opacity(0.8)))
                .padding(.bottom, 48)
                .transition(.opacity)
        }
    }
}
