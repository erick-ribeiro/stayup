import AppKit
import SwiftUI

struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow
    private var power: PowerManager { AppModel.shared.power }

    var body: some View {
        Image(systemName: power.isActive ? "cup.and.saucer.fill" : "moon.zzz")
            .font(.system(size: 15, weight: .semibold))
            .frame(width: 20, height: 20)
            .accessibilityLabel(power.isActive ? "StayUp acordado" : "StayUp em espera")
            .onReceive(NotificationCenter.default.publisher(for: .stayUpShowPanel)) { _ in
                NSApp.activate()
                openWindow(id: "panel")
            }
            .onReceive(NotificationCenter.default.publisher(for: .stayUpShowSettings)) { _ in
                NSApp.activate()
                openWindow(id: "settings")
            }
    }
}
