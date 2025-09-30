import SwiftUI

@main
struct FluashApp: App {
    @StateObject private var settingsStore: SettingsStore
    @StateObject private var router: AppRouter

    init() {
        let settingsStore = SettingsStore()
        _settingsStore = StateObject(wrappedValue: settingsStore)
        _router = StateObject(wrappedValue: AppRouter(settingsStore: settingsStore))
    }

    var body: some Scene {
        WindowGroup {
            router.makeRootView()
        }
    }
}
