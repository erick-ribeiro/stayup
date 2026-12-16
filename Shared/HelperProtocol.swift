import Foundation

/// XPC entre o app, o agente de login e o daemon root.
/// O daemon só aceita estes métodos e só executa `pmset` com argumentos fixos.
@objc(StayUpHelperXPC)
protocol StayUpHelperXPC {
    /// `hasDeadline == false` significa sessão sem prazo ("até eu desligar").
    /// A data é ignorada nesse caso. O app manda o prazo com alguns segundos
    /// de folga, para o daemon só agir se a interface travar.
    func setSleepDisabled(
        _ disabled: Bool,
        deadline: Date,
        hasDeadline: Bool,
        reply: @escaping (Bool, String) -> Void
    )

    /// Volta `disablesleep` para 0 e apaga qualquer sessão. Usado no boot,
    /// no login (se o app não estiver aberto) e no botão de restaurar.
    func ensureSleepEnabled(reply: @escaping (Bool, String) -> Void)

    func sleepIsDisabled(reply: @escaping (Bool, String) -> Void)
}
