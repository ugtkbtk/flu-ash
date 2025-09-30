import Foundation
import Combine

@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: Settings

    private let persistence: Persistence

    init(persistence: Persistence = .shared) {
        self.persistence = persistence
        self.settings = persistence.loadSettings()
    }

    func update(_ modify: (inout Settings) -> Void) {
        modify(&settings)
        save()
    }

    func save() {
        persistence.saveSettings(settings)
    }
}
