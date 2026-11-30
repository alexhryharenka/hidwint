import AppKit
import HidwintCore

/// The keyboard icon in the menu bar and its menu.
@MainActor
public final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let settings: SettingsRepository
    private let permission: AccessibilityPermissionChecking
    private let onOpenSettings: @MainActor () -> Void

    private let statusLine = NSMenuItem()
    private let doubleShiftItem = NSMenuItem()

    public init(
        settings: SettingsRepository,
        permission: AccessibilityPermissionChecking,
        onOpenSettings: @escaping @MainActor () -> Void
    ) {
        self.settings = settings
        self.permission = permission
        self.onOpenSettings = onOpenSettings
        super.init()
        configure()
    }

    public func menuWillOpen(_ menu: NSMenu) {
        refresh()
    }

    private func configure() {
        statusItem.button?.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Hidwint")

        doubleShiftItem.title = "Convert with Double Shift"
        doubleShiftItem.target = self
        doubleShiftItem.action = #selector(toggleDoubleShift)

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(doubleShiftItem)
        menu.addItem(item("Settings…", #selector(openSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("Quit Hidwint", #selector(quit), key: "q"))
        statusItem.menu = menu
        refresh()
    }

    private func refresh() {
        doubleShiftItem.state = settings.load().isDoubleShiftEnabled ? .on : .off
        if permission.isTrusted {
            statusLine.title = "Hidwint is active"
            statusLine.action = nil
        } else {
            statusLine.title = "Grant Accessibility Access…"
            statusLine.target = self
            statusLine.action = #selector(grantAccess)
        }
    }

    private func item(_ title: String, _ action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func toggleDoubleShift() {
        settings.update { $0.isDoubleShiftEnabled.toggle() }
    }

    @objc private func openSettings() {
        onOpenSettings()
    }

    @objc private func grantAccess() {
        permission.requestAccess()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
