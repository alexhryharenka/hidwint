import SwiftUI

/// Shows whether Hidwint has Accessibility access and offers to grant it.
struct AccessibilityStatusView: View {
    let isTrusted: Bool
    let onGrant: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isTrusted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .foregroundStyle(isTrusted ? .green : .orange)
                .font(.title2)

            VStack(alignment: .leading, spacing: 2) {
                Text(isTrusted ? "Accessibility access granted" : "Accessibility access required")
                Text(
                    isTrusted
                        ? "Hidwint can see key presses and retype text."
                        : "Turn on Hidwint in System Settings → Privacy & Security → Accessibility."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            if !isTrusted {
                Button("Grant Access…", action: onGrant)
            }
        }
    }
}
