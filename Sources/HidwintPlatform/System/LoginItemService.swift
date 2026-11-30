import HidwintCore
import ServiceManagement

/// "Open at Login" via `SMAppService` (requires running from the `.app` bundle).
@MainActor
public final class LoginItemService: LoginItemManaging {
    public init() {}

    public var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    public func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
