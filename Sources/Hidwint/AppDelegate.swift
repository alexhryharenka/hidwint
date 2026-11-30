import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var container: AppContainer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let container = AppContainer()
        container.start()
        self.container = container

        // Opened by the user (Finder, Spotlight, Launchpad) → show a window, so it's clear Hidwint is running.
        // Started at login → stay quietly in the menu bar.
        if !Self.wasLaunchedAtLogin {
            container.showSettings()
        }
    }

    /// Opening Hidwint again while it runs (e.g. from /Applications) shows the settings window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        container?.showSettings()
        return true
    }

    private static var wasLaunchedAtLogin: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.eventID == kAEOpenApplication
            && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
