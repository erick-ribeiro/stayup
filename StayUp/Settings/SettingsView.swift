import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        @Bindable var model = AppModel.shared
        TabView(selection: $model.settingsTab) {
            EnergySettings()
                .tabItem { Label("Energia", systemImage: "bolt.fill") }
                .tag(0)
            NetworkSettings()
                .tabItem { Label("Rede", systemImage: "wifi") }
                .tag(1)
            GeneralSettings(openWindow: openWindow)
                .tabItem { Label("Geral", systemImage: "gearshape") }
                .tag(2)
        }
        .frame(width: 560, height: 520)
    }
}

private struct EnergySettings: View {
    private var settings: SettingsStore { AppModel.shared.settings }
    private var power: PowerManager { AppModel.shared.power }

    var body: some View {
        @Bindable var settings = AppModel.shared.settings
        Form {
            Section("Tempo") {
                Picker("Tempo padrão", selection: $settings.defaultChoice) {
                    ForEach(DurationChoices.all) { choice in
                        Text(choice.title).tag(choice.id)
                    }
                }
                Text("O botão Ativar usa este tempo quando o campo personalizado está em zero.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Tampa fechada") {
                Toggle("Permitir tampa fechada", isOn: $settings.closedLidEnabled)
                Text(power.helperDescription)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button("Registrar serviço e abrir Itens de Início") {
                    power.registerHelper()
                }
                Button("Atualizar estado") {
                    power.refreshHelperStatus()
                }
                Text("Com a tampa fechada o Mac esquenta mais. Não o deixe na mochila, na cama ou em lugar fechado.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Bateria") {
                Toggle("Só funcionar na tomada", isOn: $settings.onlyOnAC)
                LabeledContent("Limite da bateria: \(settings.batteryFloor)%") {
                    Slider(
                        value: Binding(
                            get: { Double(settings.batteryFloor) },
                            set: { settings.batteryFloor = Int($0.rounded()) }
                        ),
                        in: 5...50,
                        step: 5
                    )
                    .accessibilityLabel("Limite da bateria")
                }
                Text("Fora da tomada, o modo desliga ao chegar neste nível. Com a opção de tomada ligada, ele desliga assim que o cabo sai.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Agora") {
                LabeledContent("Alimentação", value: power.power.summary)
                LabeledContent("Serviço", value: power.helperStatus == .enabled ? "Ativo" : "Inativo")
                Button("Restaurar o sono agora") {
                    power.forceRestoreSleep()
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { power.refreshHelperStatus() }
    }
}

private struct NetworkSettings: View {
    private var settings: SettingsStore { AppModel.shared.settings }
    private var network: NetworkMonitor { AppModel.shared.network }
    @State private var hotspotPassword = ""
    @State private var primaryPassword = ""
    @State private var keychainNote = ""

    var body: some View {
        @Bindable var settings = AppModel.shared.settings
        Form {
            Section("Hotspot pessoal") {
                Toggle("Conectar se a internet cair", isOn: hotspotBinding)
                TextField("Nome do hotspot", text: $settings.hotspotSSID)
                    .onChange(of: settings.hotspotSSID) { old, new in
                        guard !old.isEmpty, old != new else { return }
                        KeychainStore.delete(service: StayUpIdentity.keychainHotspot, account: old)
                        keychainNote = "O nome mudou. Salve a senha de novo."
                    }
                SecureField("Senha do hotspot", text: $hotspotPassword)
                HStack {
                    Button("Salvar senha no Keychain") { saveHotspotPassword() }
                        .disabled(hotspotPassword.isEmpty || settings.hotspotSSID.isEmpty)
                    if KeychainStore.hasPassword(service: StayUpIdentity.keychainHotspot, account: settings.hotspotSSID) {
                        Text("Senha salva no Keychain")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if !keychainNote.isEmpty {
                    Text(keychainNote)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("Testar conexão com o hotspot") {
                    Task { await network.connectHotspotNow() }
                }
                .disabled(settings.hotspotSSID.isEmpty)
            }
            Section("Rede principal") {
                TextField("Nome da rede principal (opcional)", text: $settings.primarySSID)
                    .onChange(of: settings.primarySSID) { old, new in
                        guard !old.isEmpty, old != new else { return }
                        KeychainStore.delete(service: StayUpIdentity.keychainPrimary, account: old)
                    }
                SecureField("Senha da rede principal (opcional)", text: $primaryPassword)
                HStack {
                    Button("Salvar senha no Keychain") { savePrimaryPassword() }
                        .disabled(primaryPassword.isEmpty || settings.primarySSID.isEmpty)
                    if KeychainStore.hasPassword(service: StayUpIdentity.keychainPrimary, account: settings.primarySSID) {
                        Text("Senha salva no Keychain")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text("Sem esta senha, a volta tenta a rede que o macOS já conhece.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Voltar quando a rede principal estiver estável", isOn: $settings.returnToPrimary)
                Stepper(value: $settings.stableMinutes, in: 1...30) {
                    Text("Estável por \(settings.stableMinutes) min")
                }
            }
            Section("Verificação") {
                Stepper(value: $settings.checkIntervalSeconds, in: 15...300, step: 15) {
                    Text("A cada \(settings.checkIntervalSeconds) s")
                }
                Stepper(value: $settings.failureThreshold, in: 1...10) {
                    Text("\(settings.failureThreshold) falhas seguidas")
                }
                LabeledContent("Localização") {
                    Text(LocationAccess.shared.isAuthorized ? "Permitida" : "Pendente")
                        .foregroundStyle(.secondary)
                }
                Button("Pedir permissão de Localização") {
                    LocationAccess.shared.request()
                }
                Text("O macOS exige Localização para um app ler o nome da rede Wi-Fi. O StayUp não usa GPS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(network.statusLine)
                    .font(.callout)
                Button(network.isRunning ? "Verificar agora" : "Ligar o monitor") {
                    if network.isRunning {
                        Task { await network.tick() }
                    } else if settings.hotspotEnabled {
                        network.start()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var hotspotBinding: Binding<Bool> {
        Binding(
            get: { settings.hotspotEnabled },
            set: { enabled in
                guard enabled else {
                    settings.hotspotEnabled = false
                    network.stop()
                    return
                }
                guard !settings.hotspotSSID.isEmpty else {
                    keychainNote = "Informe o nome do hotspot."
                    return
                }
                guard KeychainStore.hasPassword(service: StayUpIdentity.keychainHotspot, account: settings.hotspotSSID) else {
                    keychainNote = "Salve a senha do hotspot no Keychain antes de ligar."
                    return
                }
                settings.hotspotEnabled = true
                network.start()
            }
        )
    }

    private func saveHotspotPassword() {
        do {
            try KeychainStore.save(
                service: StayUpIdentity.keychainHotspot,
                account: settings.hotspotSSID,
                password: hotspotPassword
            )
            hotspotPassword = ""
            keychainNote = "Senha do hotspot salva no Keychain."
        } catch {
            keychainNote = error.localizedDescription
        }
    }

    private func savePrimaryPassword() {
        do {
            try KeychainStore.save(
                service: StayUpIdentity.keychainPrimary,
                account: settings.primarySSID,
                password: primaryPassword
            )
            primaryPassword = ""
            keychainNote = "Senha da rede principal salva no Keychain."
        } catch {
            keychainNote = error.localizedDescription
        }
    }
}

private struct GeneralSettings: View {
    var openWindow: OpenWindowAction
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginNote = ""
    @State private var showUninstall = false
    @State private var sudoersPresent = FileManager.default.fileExists(atPath: "/etc/sudoers.d/stayup")

    private var model: AppModel { AppModel.shared }

    var body: some View {
        Form {
            Section("Início") {
                Toggle("Abrir no login", isOn: $openAtLogin)
                    .onChange(of: openAtLogin) { _, enabled in
                        setOpenAtLogin(enabled)
                    }
                if !loginNote.isEmpty {
                    Text(loginNote)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("O agente que confere o sono no login continua instalado junto com o serviço de fundo, mesmo com esta opção desligada.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Mostrar primeiros passos") {
                    NSApp.activate()
                    openWindow(id: "onboarding")
                }
            }
            Section("Registro") {
                if model.log.events.isEmpty {
                    Text("Nenhum evento ainda. Quedas de rede e trocas de modo aparecem aqui.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(model.log.events.prefix(30)) { event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.message)
                            Text("\(event.kind.title) · \(event.date.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                    Button("Limpar registro") {
                        model.log.clear()
                    }
                }
            }
            Section("Desinstalar") {
                Button("Desinstalar StayUp", role: .destructive) {
                    showUninstall = true
                }
                if sudoersPresent {
                    Button("Remover regra antiga do sudoers") {
                        removeSudoers()
                    }
                }
                Text("A desinstalação encerra a sessão, remove o serviço, o agente e as senhas do Keychain, e restaura o sono.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent("Versão", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Desinstalar o StayUp?",
            isPresented: $showUninstall,
            titleVisibility: .visible
        ) {
            Button("Desinstalar e sair", role: .destructive) { uninstall() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("O app sai, o serviço de fundo é removido e o disablesleep volta para 0. Apague o StayUp.app em seguida.")
        }
        .onAppear {
            openAtLogin = SMAppService.mainApp.status == .enabled
            sudoersPresent = FileManager.default.fileExists(atPath: "/etc/sudoers.d/stayup")
        }
    }

    private func setOpenAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginNote = ""
        } catch {
            loginNote = error.localizedDescription
            openAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func uninstall() {
        model.network.stop()
        model.power.prepareToExit()
        PrivilegedHelper.unregisterAll()
        KeychainStore.deleteAll()
        model.log.clear()
        model.settings.reset()
        NSApp.terminate(nil)
    }

    private func removeSudoers() {
        Task {
            let stillThere = await Task.detached {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                process.arguments = [
                    "-e",
                    "do shell script \"/usr/bin/pmset -a disablesleep 0; rm -f /etc/sudoers.d/stayup\" with administrator privileges",
                ]
                try? process.run()
                process.waitUntilExit()
                return FileManager.default.fileExists(atPath: "/etc/sudoers.d/stayup")
            }.value
            sudoersPresent = stillThere
        }
    }
}
