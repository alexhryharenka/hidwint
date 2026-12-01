import HidwintCore
import SwiftUI

/// The compact panel under the menu-bar icon: master switch, layouts, modes, footer.
struct MenuBarPanel: View {
    @ObservedObject var viewModel: MenuBarPanelViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            PanelHeader(viewModel: viewModel)

            if !viewModel.isAccessibilityTrusted {
                PermissionCard { viewModel.requestAccess() }
            }

            LayoutChipsRow(chips: viewModel.chips) { viewModel.select($0) }

            modesCard
                .disabled(!viewModel.settings.isEnabled)
                .opacity(viewModel.settings.isEnabled ? 1 : 0.5)

            PanelFooter(onSettings: { viewModel.onOpenSettings() }, onQuit: { viewModel.onQuit() })
        }
        .padding(14)
        .frame(width: Theme.panelWidth)
    }

    private var modesCard: some View {
        VStack(spacing: 0) {
            PanelToggleRow(
                symbol: "wand.and.stars", title: "Auto-correct while typing",
                subtitle: "ghbdtn → привет after a space",
                isOn: binding(\.isAutoSwitchEnabled) { viewModel.setAutoSwitch($0) })
            Divider().padding(.leading, 40)
            PanelToggleRow(
                symbol: "bolt", title: "Switch mid-word",
                subtitle: "ghbd → прив right away",
                isOn: binding(\.isMidWordSwitchEnabled) { viewModel.setMidWordSwitch($0) }
            )
            .disabled(!viewModel.settings.isAutoSwitchEnabled)
            Divider().padding(.leading, 40)
            PanelToggleRow(
                symbol: "shift", title: "Double Shift",
                subtitle: "Convert the last word or selection",
                isOn: binding(\.isDoubleShiftEnabled) { viewModel.setDoubleShift($0) })
            if let app = viewModel.frontmostApp {
                Divider().padding(.leading, 40)
                PanelToggleRow(
                    symbol: "app.badge.checkmark", title: "Auto-correct in \(app.name)",
                    subtitle: "Turn off for terminals and code",
                    isOn: Binding(
                        get: { !viewModel.isFrontmostAppExcluded },
                        set: { viewModel.setAutoSwitchInFrontmostApp($0) })
                )
                .disabled(!viewModel.settings.isAutoSwitchEnabled)
            }
        }
        .background(Theme.cardBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private func binding(_ keyPath: KeyPath<AppSettings, Bool>, set: @escaping (Bool) -> Void)
        -> Binding<Bool>
    {
        Binding(get: { viewModel.settings[keyPath: keyPath] }, set: { set($0) })
    }
}

private struct PanelHeader: View {
    @ObservedObject var viewModel: MenuBarPanelViewModel

    var body: some View {
        HStack(spacing: 10) {
            HidwintMark(size: 34, isActive: viewModel.settings.isEnabled && viewModel.isAccessibilityTrusted)
            VStack(alignment: .leading, spacing: 2) {
                Text("Hidwint").font(.system(size: 15, weight: .semibold))
                HStack(spacing: 5) {
                    Circle().fill(statusColor).frame(width: 6, height: 6)
                    Text(viewModel.statusText).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Toggle(
                "Enabled",
                isOn: Binding(get: { viewModel.settings.isEnabled }, set: { viewModel.setEnabled($0) })
            )
            .toggleStyle(.switch)
            .labelsHidden()
            .help(viewModel.settings.isEnabled ? "Pause Hidwint" : "Resume Hidwint")
        }
    }

    private var statusColor: Color {
        if !viewModel.isAccessibilityTrusted { return .orange }
        return viewModel.settings.isEnabled ? .green : .secondary
    }
}

private struct PermissionCard: View {
    let onGrant: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield").font(.title3).foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 6) {
                Text("Allow Hidwint to see key presses").font(.callout.weight(.medium))
                Text("System Settings → Privacy & Security → Accessibility")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Open Settings") { onGrant() }.controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

private struct LayoutChipsRow: View {
    let chips: [MenuBarPanelViewModel.LayoutChip]
    let onSelect: (MenuBarPanelViewModel.LayoutChip) -> Void

    /// Up to four chips per row; more languages wrap onto the next row.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 6), count: max(1, min(chips.count, 4)))
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(chips) { chip in
                Button {
                    onSelect(chip)
                } label: {
                    Text(chip.code)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .foregroundStyle(chip.isCurrent ? Color.white : Color.primary)
                        .background(
                            chip.isCurrent ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Theme.cardBackground),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(chip.name)
            }
        }
    }
}

private struct PanelToggleRow: View {
    let symbol: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.brandStart)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.callout).lineLimit(1)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 8)
            Toggle(title, isOn: $isOn).toggleStyle(.switch).controlSize(.mini).labelsHidden()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }
}

private struct PanelFooter: View {
    let onSettings: () -> Void
    let onQuit: () -> Void

    var body: some View {
        HStack {
            Button {
                onSettings()
            } label: {
                Label("Settings…", systemImage: "gearshape")
            }
            Spacer()
            Button("Quit") { onQuit() }
        }
        .buttonStyle(.borderless)
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}
