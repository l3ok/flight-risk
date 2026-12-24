import SwiftUI

@main
struct FlightRiskApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .tint(Theme.sun)
                .onChange(of: phase) { if $0 == .active { model.keepAwake() } }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            switch model.screen {
            case .home: HomeView()
            case .setup: SetupView()
            case .play: PlayView()
            }
        }
        .foregroundStyle(Theme.cream)
        .fontDesign(.rounded)
    }
}
