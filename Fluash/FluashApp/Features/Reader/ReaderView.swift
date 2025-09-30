import SwiftUI
import UIKit

struct ReaderView: View {
    @StateObject var viewModel: ReaderViewModel
    @State private var lookupWord: String?

    init(viewModel: ReaderViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            content
            controlsOverlay
        }
        .onTapGesture { viewModel.handlePlayerTap() }
        .simultaneousGesture(doubleTapGesture)
        .simultaneousGesture(speedBoostGesture)
        .sheet(item: $lookupWord) { word in
            DictionaryView(word: word)
        }
    }

    private var content: some View {
        GeometryReader { proxy in
            let token = currentToken
            Group {
                if let token {
                    switch token.kind {
                    case .word(let text):
                        WordView(text: text) { lookupWord = $0 }
                    case .figure(let image):
                        FigureView(token: token, image: image) { delta in
                            viewModel.adjustDwell(for: token.id, delta: delta)
                        }
                    case .equation(let str):
                        EquationView(text: str)
                    }
                } else {
                    Text("Tap to start")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .contentShape(Rectangle())
        }
    }

    private var controlsOverlay: some View {
        VStack {
            HStack {
                Slider(value: Binding(
                    get: { Double(viewModel.wpm) },
                    set: { viewModel.updateWPM(Int($0)) }
                ), in: 150...1200, step: 10)
                    .tint(.orange)
                Text("\(viewModel.wpm) WPM")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding()

            Spacer()

            HStack {
                Toggle(isOn: $viewModel.isSpeechEnabled) {
                    Text("TTS")
                        .foregroundColor(.white)
                }
                .toggleStyle(.switch)
                .labelsHidden()
                .padding()
            }
        }
        .padding()
    }

    private var currentToken: RSVPToken? {
        let index = viewModel.player.index
        guard viewModel.tokens.indices.contains(index) else { return nil }
        return viewModel.tokens[index]
    }

    private var doubleTapGesture: some Gesture {
        SpatialTapGesture(count: 2)
            .onEnded { value in
                let width = UIScreen.main.bounds.width
                if value.location.x > width * 0.66 {
                    viewModel.handleForward()
                } else if value.location.x < width * 0.33 {
                    viewModel.handleBackward()
                } else {
                    viewModel.handlePlayerTap()
                }
            }
    }

    private var speedBoostGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.1)
            .onChanged { _ in viewModel.handleSpeedMultiplier(1.7) }
            .onEnded { _ in viewModel.handleSpeedMultiplier(1.0) }
    }
}

private struct WordView: View {
    let text: String
    var onLookup: (String) -> Void

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespaces)
    }

    private var segments: (String, String) {
        guard !trimmed.isEmpty else { return ("", "") }
        let index = orpIndex(for: trimmed)
        let splitIndex = trimmed.index(trimmed.startIndex, offsetBy: min(index, trimmed.count))
        let prefix = String(trimmed[..<splitIndex])
        let suffix = String(trimmed[splitIndex...])
        return (prefix, suffix)
    }

    var body: some View {
        Group {
            if trimmed.isEmpty {
                Text("•")
                    .foregroundColor(.white.opacity(0.4))
            } else {
                Text(segments.0).foregroundColor(.orange)
                + Text(segments.1).foregroundColor(.white)
            }
        }
        .font(.system(size: 48, weight: .semibold, design: .rounded))
        .contentShape(Rectangle())
        .contextMenu {
            if !trimmed.isEmpty {
                Button("Look Up") { onLookup(trimmed) }
            }
        }
    }

    private func orpIndex(for word: String) -> Int {
        switch word.count {
        case 0...3: return 1
        case 4...7: return 2
        default: return 3
        }
    }
}

private struct FigureView: View {
    let token: RSVPToken
    let image: UIImage
    var onAdjust: (TimeInterval) -> Void

    private var dwell: Double {
        token.dwellOverride ?? token.baseDuration
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 300)
                .cornerRadius(12)
            Text(String(format: "%.1fs", dwell))
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
            HStack(spacing: 24) {
                Button(action: { onAdjust(-0.5) }) {
                    Label("Shorter", systemImage: "minus.circle")
                }
                Button(action: { onAdjust(0.5) }) {
                    Label("Longer", systemImage: "plus.circle")
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

private struct EquationView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 40, weight: .regular, design: .monospaced))
            .foregroundColor(.white)
            .padding()
            .border(Color.white.opacity(0.2))
    }
}

private struct DictionaryView: UIViewControllerRepresentable {
    let word: String

    func makeUIViewController(context: Context) -> UIReferenceLibraryViewController {
        UIReferenceLibraryViewController(term: word)
    }

    func updateUIViewController(_ uiViewController: UIReferenceLibraryViewController, context: Context) {}
}

private extension String: Identifiable {
    public var id: String { self }
}
