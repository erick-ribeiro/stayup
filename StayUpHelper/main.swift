import Foundation

if getuid() != 0 {
    fputs("StayUpHelper: não está rodando como root. Aprove o serviço em Itens de Início.\n", stderr)
}

let delegate = HelperDelegate()
let listener = NSXPCListener(machServiceName: StayUpIdentity.helperMachService)
listener.delegate = delegate

LeaseCenter.shared.resetOnLaunch()
listener.resume()
dispatchMain()
