import SwiftUI
import UIKit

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

    private var effectiveInterfaceStyle: UIUserInterfaceStyle {
        if tabManager.isPrivateModeActive {
            return .dark
        }
        switch tabManager.preferences.appearance {
        case .dark: return .dark
        case .light: return .light
        case .system: return .unspecified
        }
    }

    var body: some Scene {
        WindowGroup {
            MainBrowserView(tabManager: tabManager)
                .tint(GlassTheme.neonPurple)
                .preferredColorScheme(effectiveColorScheme)
                .onAppear {
                    applyWindowStyle(effectiveInterfaceStyle)
                }
                .onChange(of: tabManager.preferences.appearance) { _ in
                    applyWindowStyle(effectiveInterfaceStyle)
                }
                .onChange(of: tabManager.activeTabID) { _ in
                    applyWindowStyle(effectiveInterfaceStyle)
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                applyWindowStyle(effectiveInterfaceStyle)
            } else {
                tabManager.saveSession()
            }
        }
    }

    private func applyWindowStyle(_ style: UIUserInterfaceStyle) {
        DispatchQueue.main.async {
            for scene in UIApplication.shared.connectedScenes {
                guard let windowScene = scene as? UIWindowScene else { continue }
                for window in windowScene.windows {
                    if window.overrideUserInterfaceStyle != style {
                        window.overrideUserInterfaceStyle = style
                    }
                }
            }
        }
    }
}
