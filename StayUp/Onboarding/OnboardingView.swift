import AppKit
import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    private var settings: SettingsStore { AppModel.shared.settings }
    private var power: PowerManager { AppModel.shared.power }
    private let lastPage = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            pageContent
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            HStack {
                if page > 0 {
                    Button("Voltar") { page -= 1 }
                        .buttonStyle(.glass)
                }
                Spacer()
                Button(page == lastPage ? "Começar" : "Continuar") {
                    if page == lastPage {
                        finish()
                    } else {
                        page += 1
                    }
                }
                .buttonStyle(.glassProminent)
            }
        }
        .padding(24)
        .frame(width: 520, height: 480)
        .onAppear { NSApp.activate() }
        .onDisappear { settings.didFinishOnboarding = true }
    }

    @ViewBuilder
    private var pageContent: some View {
        switch page {
        case 0:
            card {
                Text("StayUp")
                    .font(.largeTitle.weight(.semibold))
                Text("Mantém o Mac acordado pelo tempo que você escolher e, se o Wi-Fi perder a internet, entra no hotspot do seu iPhone.")
                    .foregroundStyle(.secondary)
                Label("30 min até 8 h, ou até você desligar", systemImage: "cup.and.saucer.fill")
                Label("Tampa aberta sem senha de administrador", systemImage: "laptopcomputer")
                Label("Tampa fechada só com um serviço que você aprova", systemImage: "lock.fill")
            }
        case 1:
            card {
                Text("A tampa fechada esquenta")
                    .font(.title2.weight(.semibold))
                Text("Com o sono desligado e a tampa fechada, o Mac continua trabalhando sem a folga de uma tampa aberta. Ele esquenta mais.")
                    .foregroundStyle(.secondary)
                Text("Não o deixe na mochila, na cama ou em qualquer lugar fechado enquanto o StayUp estiver ativo.")
                    .font(.headline)
                Toggle("Entendi o aviso de calor", isOn: Binding(
                    get: { settings.heatAcknowledged },
                    set: { settings.heatAcknowledged = $0 }
                ))
            }
        case 2:
            card {
                Text("Permissões")
                    .font(.title2.weight(.semibold))
                Text("O serviço de fundo só executa dois comandos: ligar e desligar o disablesleep. Se o macOS pedir senha, ela fica no diálogo do sistema. O StayUp não a recebe.")
                    .foregroundStyle(.secondary)
                Button("Registrar serviço e abrir Itens de Início") {
                    power.registerHelper()
                }
                .buttonStyle(.glass)
                Text("A Localização serve só para ler o nome da rede Wi-Fi. É uma exigência do macOS desde o Catalina. Não há GPS nem histórico de lugar.")
                    .foregroundStyle(.secondary)
                Button("Permitir leitura do nome da rede") {
                    LocationAccess.shared.request()
                }
                .buttonStyle(.glass)
                Text("O aviso de 5 minutos e os alertas do hotspot usam as notificações do sistema.")
                    .foregroundStyle(.secondary)
                Button("Permitir avisos") {
                    Task { _ = await AppModel.shared.notifications.requestAuthorization() }
                }
                .buttonStyle(.glass)
            }
        default:
            card {
                Text("Pronto para testar")
                    .font(.title2.weight(.semibold))
                Text("O ícone da lua fica na barra de menus. Escolha 30 min para o primeiro teste: a tela pode apagar, e o Mac não deve dormir por inatividade.")
                    .foregroundStyle(.secondary)
                Text("A tampa fechada só fica protegida depois que o serviço aparecer como ativo em Itens de Início.")
                    .foregroundStyle(.secondary)
                Label("Preferências em Energia, Rede e Geral", systemImage: "gearshape")
            }
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func finish() {
        settings.didFinishOnboarding = true
        dismiss()
    }
}
