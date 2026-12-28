import SwiftUI

/// The gear that opens Settings. It goes in the toolbar of every tab but Search.
struct SettingsButton: View {
  @State private var isPresented = false

  var body: some View {
    Button("Settings", systemImage: "gearshape") { isPresented = true }
      .sheet(isPresented: $isPresented) { SettingsScreen() }
  }
}

/// Stands in for Settings, which isn't built yet.
private struct SettingsScreen: View {
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      ContentUnavailableView {
        Label("No Settings Yet", systemImage: "gearshape")
      } description: {
        Text("There's nothing to set up.")
      }
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done", systemImage: "checkmark") { dismiss() }
        }
      }
    }
  }
}
