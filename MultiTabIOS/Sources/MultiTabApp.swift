import SwiftUI

@main
struct MultiTabApp: App {
    @StateObject private var tabManager = TabManager()
    @Environment(\.scenePhase) private var scenePhase

    private var effectiveColorScheme: ColorScheme? {
        if tabManager.isPrivateModeActive {
            return .dark
        }
        return tabManager.preferences.appearance.colorScheme
    }

    var body: some Scene {
        WindowGroup {
            MainBrowserView(tabManager: tabManager)
                .tint(Color("AccentColor"))
                .preferredColorScheme(effectiveColorScheme)
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                tabManager.saveSession()
            }
        }
    }
}
