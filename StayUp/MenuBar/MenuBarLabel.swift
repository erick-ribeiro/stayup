import AppKit
import SwiftUI

struct MenuBarLabel: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var offeredOnboarding = false
    private var power: PowerManager { AppModel.shared.power }
    private var network: NetworkMonitor { AppModel.shared.network }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 4) {
                Image(systemName: power.isActive ? "cup.and.saucer.fill" : "moon.zzz")
                    .contentTransition(.symbolEffect(.replace))
                    .symbolEffect(.pulse, isActive: power.isActive && !reduceMotion)
                if let remaining = power.compactRemaining(at: context.date) {
                    Text(remaining)
                        .monospacedDigit()
                }
                if network.isOnHotspot {
                    Image(systemName: "personalhotspot")
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(power.isActive ? "StayUp acordado" : "StayUp em espera")
            .accessibilityValue(power.spokenRemaining(at: context.date))
        }
        .task {
            AppModel.shared.start()
            guard !offeredOnboarding else { return }
            offeredOnboarding = true
            guard !AppModel.shared.settings.didFinishOnboarding else { return }
            NSApp.activate()
            openWindow(id: "onboarding")
        }
    }
}
