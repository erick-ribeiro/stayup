import AppKit
import SwiftUI

extension Notification.Name {
    static let stayUpShowPanel = Notification.Name("stayup.showPanel")
    static let stayUpShowSettings = Notification.Name("stayup.showSettings")
}

@main
struct StayUpApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuPanel()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)

        Window("StayUp", id: "panel") {
            MenuPanel()
        }
        .windowResizability(.contentSize)
        .defaultPosition(.topTrailing)

        Window("Preferências", id: "settings") {
            SettingsView()
        }
        .windowResizability(.contentSize)

        Settings {
            SettingsView()
        }

        Window("Primeiros passos", id: "onboarding") {
            OnboardingView()
        }
        .defaultLaunchBehavior(.suppressed)
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate()
        Task { @MainActor in
            AppModel.shared.start()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NSApp.activate()
        if !flag {
            NotificationCenter.default.post(name: .stayUpShowPanel, object: nil)
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated {
            AppModel.shared.power.prepareToExit()
        }
    }
}
