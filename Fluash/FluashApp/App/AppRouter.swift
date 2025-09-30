import SwiftUI

@MainActor
final class AppRouter: ObservableObject {
    let settingsStore: SettingsStore
    let libraryViewModel: LibraryViewModel

    init(settingsStore: SettingsStore) {
        self.settingsStore = settingsStore
        self.libraryViewModel = LibraryViewModel(settingsStore: settingsStore)
    }

    func makeRootView() -> some View {
        LibraryView(viewModel: libraryViewModel)
    }
}
