import AppKit
import SwiftUI

struct MenuPanel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Namespace private var glassNamespace

    @State private var hours = 0
    @State private var minutes = 0
    @State private var showHeat = false
    @State private var pendingMinutes: Int?

    private var model: AppModel { AppModel.shared }
    private var power: PowerManager { model.power }
    private var network: NetworkMonitor { model.network }
    private var settings: SettingsStore { model.settings }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            sessionCard
            if let reason = power.blockReason {
                notice(reason, symbol: "exclamationmark.triangle.fill")
            }
            if power.isActive, settings.closedLidEnabled {
                notice(
                    "Com a tampa fechada o Mac esquenta. Não o coloque na mochila.",
                    symbol: "thermometer.medium"
                )
            }
            networkCard
            footer
        }
        .padding(16)
        .frame(width: 360)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var sessionCard: some View {
        GlassEffectContainer(spacing: 8) {
            VStack(alignment: .leading, spacing: 12) {
                hero
                if showHeat {
                    heatGate
                } else if power.isActive {
                    activeActions
                } else {
                    presets
                    customStart
                }
            }
        }
    }

    private var hero: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: power.isActive ? "cup.and.saucer.fill" : "moon.zzz")
                    .font(.system(size: 28))
                    .contentTransition(.symbolEffect(.replace))
                    .symbolEffect(.pulse, isActive: power.isActive && !reduceMotion)
                    .frame(width: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(power.isActive ? "Acordado" : "Pode dormir")
                        .font(.headline)
                    Text(power.isActive ? power.longRemaining(at: context.date) : idleHeadline)
                        .font(.largeTitle.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(power.isEndingSoon && contrast != .increased ? AnyShapeStyle(.orange) : AnyShapeStyle(.primary))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    if power.isEndingSoon {
                        Label("Acaba em breve", systemImage: "clock.badge.exclamationmark")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if power.isActive, power.sleepDisabled {
                        Text("Tampa fechada protegida")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if !power.isActive {
                        Text("Escolha um tempo para manter o Mac acordado.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(power.isActive ? "StayUp acordado" : "StayUp pode dormir")
            .accessibilityValue(power.spokenRemaining(at: context.date))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .glassEffectID("stayup-status", in: glassNamespace)
    }

    private var presets: some View {
        VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: DurationChoices.all.count, by: 2)), id: \.self) { index in
                HStack(spacing: 8) {
                    presetButton(DurationChoices.all[index])
                    if index + 1 < DurationChoices.all.count {
                        presetButton(DurationChoices.all[index + 1])
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func presetButton(_ choice: DurationChoice) -> some View {
        Button {
            requestStart(choice.minutes)
        } label: {
            Text(choice.title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .glassEffectID(choice.id, in: glassNamespace)
    }

    private var customStart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tempo personalizado")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                durationField(title: "Horas", value: $hours, range: 0...24)
                durationField(title: "Minutos", value: $minutes, range: 0...minuteLimit)
            }
            .onChange(of: hours) { _, newValue in
                if newValue >= 24 { minutes = 0 }
            }
            Text(customCaption)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button {
                let custom = hours * 60 + minutes
                requestStart(DurationChoices.resolve(customMinutes: custom, defaultChoice: settings.defaultChoice))
            } label: {
                Text("Ativar")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .glassEffectID("activate", in: glassNamespace)
        }
    }

    private var activeActions: some View {
        VStack(spacing: 8) {
            Button("Desligar") {
                power.stop(reason: "Você desligou o modo.", origin: .user)
            }
            .frame(maxWidth: .infinity)
            .buttonStyle(.glass)
            if !power.isIndefinite {
                Button("Estender 30 min") {
                    power.extend()
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.glass)
                .glassEffectID("extend", in: glassNamespace)
            }
        }
    }

    private var heatGate: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A tampa fechada esquenta o Mac")
                .font(.headline)
            Text("Ele continua trabalhando sem a ventilação da tampa aberta. Não o deixe na mochila, na cama ou em lugar fechado enquanto o StayUp estiver ativo.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Entendi, ativar") {
                settings.heatAcknowledged = true
                showHeat = false
                power.start(minutes: pendingMinutes)
            }
            .frame(maxWidth: .infinity)
            .buttonStyle(.glassProminent)
            Button("Cancelar") {
                showHeat = false
            }
            .frame(maxWidth: .infinity)
            .buttonStyle(.glass)
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var networkCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: network.path.symbol)
                    .font(.title3)
                    .symbolEffect(.bounce, value: network.path)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(network.ssid ?? "Sem nome de rede")
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Text(network.statusLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Text(network.path.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Button(settings.hotspotSSID.isEmpty ? "Escolher rede de reserva" : "Rede de reserva: \(settings.hotspotSSID)") {
                openSettings(tab: 1)
            }
            .buttonStyle(.glass)
            .frame(maxWidth: .infinity)
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(power.power.summary, systemImage: batterySymbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            if settings.onlyOnAC {
                Text(power.power.onAC ? "Só funciona na tomada" : "Só funciona na tomada. Ligue o carregador, ou desligue essa opção em Preferências.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Button("Preferências") {
                    openSettings(tab: 0)
                }
                .buttonStyle(.glass)
                Spacer()
                Button("Sair") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.glass)
            }
        }
    }

    private var batterySymbol: String {
        guard let percent = power.power.batteryPercent else { return "powerplug.fill" }
        let level: String
        switch percent {
        case 88...: level = "battery.100percent"
        case 63..<88: level = "battery.75percent"
        case 38..<63: level = "battery.50percent"
        case 13..<38: level = "battery.25percent"
        default: level = "battery.0percent"
        }
        return power.power.onAC ? "\(level).bolt" : level
    }

    private func durationField(title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Stepper(value: value, in: range) {
                Text("\(value.wrappedValue)")
                    .font(.title3.monospacedDigit())
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityLabel(title)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func openSettings(tab: Int) {
        AppModel.shared.settingsTab = tab
        NSApp.activate()
        NotificationCenter.default.post(name: .stayUpShowSettings, object: nil)
    }

    private var idleHeadline: String {
        if settings.defaultChoice < 0 { return "Até você desligar" }
        return TimeFormatting.long(remaining: settings.defaultChoice * 60)
    }

    private var minuteLimit: Int { hours >= 24 ? 0 : 59 }

    private var customCaption: String {
        let custom = hours * 60 + minutes
        if custom > 0 {
            return "O botão usa \(TimeFormatting.long(remaining: custom * 60))."
        }
        if settings.defaultChoice < 0 {
            return "O botão usa até você desligar."
        }
        return "O botão usa o padrão, \(TimeFormatting.long(remaining: settings.defaultChoice * 60))."
    }

    private func requestStart(_ minutes: Int?) {
        power.clearBlockReason()
        if settings.closedLidEnabled, !settings.heatAcknowledged {
            pendingMinutes = minutes
            showHeat = true
            return
        }
        showHeat = false
        power.start(minutes: minutes)
    }

    private func notice(_ text: String, symbol: String) -> some View {
        Label {
            Text(text)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
        }
        .foregroundStyle(.primary)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
