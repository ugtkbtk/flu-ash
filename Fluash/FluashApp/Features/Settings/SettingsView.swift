import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        Form {
            Section(header: Text("Speed")) {
                Stepper(value: Binding(
                    get: { store.settings.wpmDefault },
                    set: { store.update { $0.wpmDefault = $1 } }
                ), in: 150...1200, step: 10) {
                    HStack {
                        Text("Words per minute")
                        Spacer()
                        Text("\(store.settings.wpmDefault)")
                            .foregroundColor(.secondary)
                    }
                }
                Stepper(value: Binding(
                    get: { store.settings.punctuationPauseMs },
                    set: { store.update { $0.punctuationPauseMs = $1 } }
                ), in: 100...1000, step: 50) {
                    HStack {
                        Text("Punctuation pause (ms)")
                        Spacer()
                        Text("\(store.settings.punctuationPauseMs)")
                            .foregroundColor(.secondary)
                    }
                }
            }
            Section(header: Text("Dwell")) {
                Stepper(value: Binding(
                    get: { store.settings.dwellFigureMs },
                    set: { store.update { $0.dwellFigureMs = $1 } }
                ), in: 500...6000, step: 250) {
                    HStack {
                        Text("Figure dwell (ms)")
                        Spacer()
                        Text("\(store.settings.dwellFigureMs)")
                            .foregroundColor(.secondary)
                    }
                }
                Stepper(value: Binding(
                    get: { store.settings.dwellEquationMs },
                    set: { store.update { $0.dwellEquationMs = $1 } }
                ), in: 500...6000, step: 250) {
                    HStack {
                        Text("Equation dwell (ms)")
                        Spacer()
                        Text("\(store.settings.dwellEquationMs)")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Settings")
    }
}
