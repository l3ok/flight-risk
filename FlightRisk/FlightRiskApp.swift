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
                .onChange(of: phase) {
                    if $0 == .active { model.keepAwake(); model.booth.comeBack() } else { model.booth.leave() }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Backdrop(dim: model.screen == .home ? 0.05 : model.screen == .play ? 0.3 : 0.45)
            switch model.screen {
            case .home: HomeView()
            case .setup: SetupView(clubs: model.clubs)
            case .play: PlayView()
            }
        }
        .modifier(ClubDoor(clubs: model.clubs))
        .foregroundStyle(model.theme.cream)
        .fontDesign(model.theme.design)
        .tint(model.theme.sun)
        .environment(\.theme, model.theme)
    }
}
