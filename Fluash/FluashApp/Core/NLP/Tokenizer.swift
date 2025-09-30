import Foundation
import NaturalLanguage

final class Tokenizer {
    private let tokenizer = NLTokenizer(unit: .word)

    func makeTokens(from lines: [String], settings: Settings) -> [RSVPToken] {
        lines.flatMap { tokens(forLine: $0, settings: settings) }
    }

    func tokens(forLine line: String, settings: Settings) -> [RSVPToken] {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        let words = splitWords(trimmed)
        var results: [RSVPToken] = []
        for word in words where !word.isEmpty {
            let base = baseDuration(for: word, wpm: settings.wpmDefault)
            results.append(RSVPToken(kind: .word(word), baseDuration: base, dwellOverride: nil))
        }
        if let last = trimmed.last, isSentenceTerminator(last) {
            let pause = TimeInterval(settings.punctuationPauseMs) / 1000.0
            results.append(RSVPToken(kind: .word(""), baseDuration: pause, dwellOverride: nil))
        }
        return results
    }

    private func splitWords(_ string: String) -> [String] {
        tokenizer.string = string
        var result: [String] = []
        tokenizer.enumerateTokens(in: string.startIndex..<string.endIndex) { range, _ in
            result.append(String(string[range]))
            return true
        }
        return result
    }

    private func baseDuration(for word: String, wpm: Int) -> TimeInterval {
        let wordsPerSecond = max(1.0, Double(wpm) / 60.0)
        let base = 1.0 / wordsPerSecond
        let extra = max(0, word.count - 5)
        return base * (1.0 + Double(extra) * 0.05)
    }

    private func isSentenceTerminator(_ char: Character) -> Bool {
        return ".!?。！？」）".contains(char)
    }
}
