import SwiftUI

/// Root of the Settings window.
struct SettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        TabView {
            GeneralSettingsView(viewModel: viewModel)
                .tabItem { Label("General", systemImage: "gearshape") }
            AppRulesSettingsView(viewModel: viewModel)
                .tabItem { Label("Apps", systemImage: "square.grid.2x2") }
        }
        .frame(width: 540, height: 420)
        .alert(
            "Hidwint",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } }),
            actions: { Button("OK") {} },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }
}
