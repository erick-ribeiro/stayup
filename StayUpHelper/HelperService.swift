import Foundation

final class HelperService: NSObject, StayUpHelperXPC {
    let id = UUID()

    func setSleepDisabled(
        _ disabled: Bool,
        deadline: Date,
        hasDeadline: Bool,
        reply: @escaping (Bool, String) -> Void
    ) {
        if disabled {
            LeaseCenter.shared.begin(id: id, deadline: hasDeadline ? deadline : nil) { error in
                reply(error == nil, error?.localizedDescription ?? "")
            }
        } else {
            LeaseCenter.shared.end(id: id) { error in
                reply(error == nil, error?.localizedDescription ?? "")
            }
        }
    }

    func ensureSleepEnabled(reply: @escaping (Bool, String) -> Void) {
        LeaseCenter.shared.ensureEnabled { error in
            reply(error == nil, error?.localizedDescription ?? "")
        }
    }

    func sleepIsDisabled(reply: @escaping (Bool, String) -> Void) {
        LeaseCenter.shared.readDisabled { result in
            switch result {
            case .success(let disabled):
                reply(disabled, "")
            case .failure(let error):
                reply(false, error.localizedDescription)
            }
        }
    }

    func endFromInvalidation() {
        LeaseCenter.shared.end(id: id) { _ in }
    }
}
