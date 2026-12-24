import SwiftUI

@main
struct MultiTabApp: App {
    @StateObject private var tabManager = TabManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainBrowserView(tabManager: tabManager)
                .tint(Color("AccentColor"))
                .preferredColorScheme(tabManager.preferences.appearance.colorScheme)
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                tabManager.saveSession()
            }
        }
    }
}
