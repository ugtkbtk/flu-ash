import Foundation
import Combine
import AVFoundation
import SwiftUI
import UIKit

@MainActor
final class ReaderViewModel: ObservableObject {
    @Published var book: Book
    @Published var tokens: [RSVPToken] = [] {
        didSet { player.tokens = tokens }
    }
    @Published var wpm: Int
    @Published var isSpeechEnabled: Bool = false {
        didSet { handleSpeechToggle() }
    }

    let player = RSVPPlayer()

    private let settingsStore: SettingsStore
    private let persistence: Persistence
    private let extractor: PDFTextExtractor
    private let tokenizer: Tokenizer
    private let figureDetector: PDFFigureDetector
    private let equationHeuristics: PDFEquationHeuristics
    private weak var libraryViewModel: LibraryViewModel?

    private let speechSynthesizer = AVSpeechSynthesizer()
    private var cancellables: Set<AnyCancellable> = []

    private var sourcePages: [PDFPageContent] = []
    private var figureMap: [Int: [UIImage]] = [:]

    init(book: Book,
         settingsStore: SettingsStore,
         libraryViewModel: LibraryViewModel?,
         persistence: Persistence = .shared,
         extractor: PDFTextExtractor = PDFTextExtractor(),
         tokenizer: Tokenizer = Tokenizer(),
         figureDetector: PDFFigureDetector = PDFFigureDetector(),
         equationHeuristics: PDFEquationHeuristics = PDFEquationHeuristics()) {
        self.book = book
        self.settingsStore = settingsStore
        self.persistence = persistence
        self.extractor = extractor
        self.tokenizer = tokenizer
        self.figureDetector = figureDetector
        self.equationHeuristics = equationHeuristics
        self.libraryViewModel = libraryViewModel
        self.wpm = settingsStore.settings.wpmDefault

        setupBindings()
        loadDocument()
    }

    func updateWPM(_ value: Int) {
        wpm = value
        settingsStore.update { $0.wpmDefault = value }
        regenerateTokens()
    }

    func adjustDwell(for tokenID: UUID, delta: TimeInterval) {
        guard let index = tokens.firstIndex(where: { $0.id == tokenID }) else { return }
        var token = tokens[index]
        let current = token.dwellOverride ?? token.baseDuration
        token.dwellOverride = max(0.5, current + delta)
        tokens[index] = token
        player.tokens = tokens
    }

    func handlePlayerTap() {
        player.toggle()
        if player.isPlaying {
            speakIfNeeded(for: player.index)
        } else {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
    }

    func handleForward() {
        player.forward()
        speakIfNeeded(for: player.index)
    }

    func handleBackward() {
        player.back()
        speakIfNeeded(for: player.index)
    }

    func handleSpeedMultiplier(_ multiplier: Double) {
        player.speedMultiplier = multiplier
    }

    func resumeFromSavedState() {
        let states = libraryViewModel?.readingStates ?? persistence.loadReadingStates()
        if let state = states[book.id], state.tokenIndex < tokens.count {
            player.index = state.tokenIndex
            player.tokens = tokens
        }
    }

    private func setupBindings() {
        player.$index
            .sink { [weak self] index in
                guard let self else { return }
                Task { await self.persistProgress(tokenIndex: index) }
                self.speakIfNeeded(for: index)
            }
            .store(in: &cancellables)

        player.$isPlaying
            .sink { [weak self] playing in
                guard let self else { return }
                if !playing {
                    self.speechSynthesizer.stopSpeaking(at: .immediate)
                }
            }
            .store(in: &cancellables)
    }

    private func loadDocument() {
        sourcePages = extractor.extract(from: book.fileURL)
        figureMap = figureDetector.detectFigures(from: book.fileURL)
        regenerateTokens()
        resumeFromSavedState()
    }

    private func regenerateTokens() {
        var settings = settingsStore.settings
        settings.wpmDefault = wpm
        let allLines = sourcePages.flatMap { $0.lines }
        let equationIndices = equationHeuristics.detectEquationLines(in: allLines)

        var combined: [RSVPToken] = []
        var lineCursor = 0
        for page in sourcePages {
            for line in page.lines {
                defer { lineCursor += 1 }
                if equationIndices.contains(lineCursor) {
                    let duration = TimeInterval(settings.dwellEquationMs) / 1000.0
                    combined.append(RSVPToken(kind: .equation(line), baseDuration: duration, dwellOverride: nil))
                } else {
                    combined.append(contentsOf: tokenizer.tokens(forLine: line, settings: settings))
                }
            }
            if let figures = figureMap[page.pageIndex] {
                let duration = TimeInterval(settings.dwellFigureMs) / 1000.0
                for image in figures {
                    combined.append(RSVPToken(kind: .figure(image), baseDuration: duration, dwellOverride: nil))
                }
            }
        }

        tokens = combined
        player.tokens = combined
    }

    private func handleSpeechToggle() {
        if !isSpeechEnabled {
            speechSynthesizer.stopSpeaking(at: .immediate)
        } else {
            speakIfNeeded(for: player.index)
        }
    }

    private func speakIfNeeded(for index: Int) {
        guard isSpeechEnabled,
              tokens.indices.contains(index) else { return }
        let token = tokens[index]
        guard case .word(let word) = token.kind, !word.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: word)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        speechSynthesizer.speak(utterance)
    }

    private func persistProgress(tokenIndex: Int) async {
        guard tokens.indices.contains(tokenIndex) else { return }
        let state = ReadingState(bookId: book.id,
                                 tokenIndex: tokenIndex,
                                 wpm: wpm,
                                 lastOpenedAt: Date())
        libraryViewModel?.updateReadingState(state)
        libraryViewModel?.setLastOpened(book)
    }
}
