import AppKit
import HidwintCore
import SwiftUI

/// The fan icon in the menu bar. Click → compact panel; the fan spins when a layout is switched.
@MainActor
public final class MenuBarController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private let viewModel: MenuBarPanelViewModel
    private let settings: SettingsRepository
    private var spinTimer: Timer?
    private let notice = NSPopover()
    private var noticeTimer: Timer?

    public init(
        viewModel: MenuBarPanelViewModel,
        settings: SettingsRepository,
        layoutChanges: LayoutChangeObserving,
        onOpenSettings: @escaping @MainActor () -> Void
    ) {
        self.viewModel = viewModel
        self.settings = settings
        super.init()

        viewModel.onOpenSettings = { [weak self] in
            self?.popover.performClose(nil)
            onOpenSettings()
        }
        viewModel.onQuit = { NSApp.terminate(nil) }
        layoutChanges.observeLayoutChanges { [weak viewModel] in viewModel?.refreshLayouts() }

        configurePopover()
        configureButton()
    }

    /// A short spin of the fan — feedback that Hidwint switched the layout.
    public func spin() {
        spinTimer?.invalidate()
        var frame = 0
        let frames = 8
        spinTimer = Timer.scheduledTimer(withTimeInterval: 0.035, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                frame += 1
                let angle = CGFloat(frame) / CGFloat(frames) * (.pi / 2)
                self.updateIcon(rotation: frame >= frames ? 0 : angle)
                if frame >= frames {
                    self.spinTimer?.invalidate()
                    self.spinTimer = nil
                }
            }
        }
    }

    /// A short message under the icon that closes by itself ("Added to exceptions: вітаю").
    public func showNotice(_ text: String) {
        guard let button = statusItem.button else { return }
        if popover.isShown { popover.performClose(nil) }
        notice.behavior = .applicationDefined
        notice.animates = true
        notice.contentViewController = NSHostingController(
            rootView: Text(text).font(.callout).padding(.horizontal, 14).padding(.vertical, 10)
                .fixedSize(horizontal: false, vertical: true).frame(maxWidth: 320))
        notice.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        noticeTimer?.invalidate()
        noticeTimer = Timer.scheduledTimer(withTimeInterval: Self.noticeDuration, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.notice.performClose(nil) }
        }
    }

    private static let noticeDuration: TimeInterval = 2.5

    /// Re-draws the icon (dimmed when paused).
    public func updateIcon(rotation: CGFloat = 0) {
        statusItem.button?.image = MenuBarIcon.image(rotation: rotation, isActive: settings.load().isEnabled)
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePanel)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        updateIcon()
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.delegate = self
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: MenuBarPanel(viewModel: viewModel))
    }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = statusItem.button else { return }
        // Read the frontmost app before Hidwint activates itself.
        viewModel.refresh()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }
}

extension MenuBarController: NSPopoverDelegate {
    public func popoverDidClose(_ notification: Notification) {
        updateIcon()
    }
}
