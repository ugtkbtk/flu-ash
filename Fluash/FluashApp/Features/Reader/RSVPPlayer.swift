import Foundation
import Combine

final class RSVPPlayer: ObservableObject {
    @Published var isPlaying: Bool = false
    @Published var index: Int = 0
    @Published var tokens: [RSVPToken] = []

    var speedMultiplier: Double = 1.0

    private var timer: DispatchSourceTimer?

    func start() {
        guard !tokens.isEmpty else { return }
        if index >= tokens.count { index = 0 }
        isPlaying = true
        scheduleNext()
    }

    func stop() {
        isPlaying = false
        timer?.cancel()
        timer = nil
    }

    func toggle() {
        isPlaying ? stop() : start()
    }

    func forward(_ amount: Int = 5) {
        index = min(tokens.count - 1, index + amount)
    }

    func back(_ amount: Int = 5) {
        index = max(0, index - amount)
    }

    func jump(to newIndex: Int) {
        guard tokens.indices.contains(newIndex) else { return }
        index = newIndex
    }

    private func scheduleNext() {
        timer?.cancel()
        timer = nil
        guard isPlaying, index < tokens.count else { return }
        let token = tokens[index]
        let duration = max(0.05, (token.dwellOverride ?? token.baseDuration) / speedMultiplier)
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global(qos: .userInitiated))
        timer.schedule(deadline: .now() + duration)
        timer.setEventHandler { [weak self] in
            DispatchQueue.main.async {
                guard let self else { return }
                let nextIndex = self.index + 1
                if nextIndex >= self.tokens.count {
                    self.stop()
                } else {
                    self.index = nextIndex
                    self.scheduleNext()
                }
            }
        }
        self.timer = timer
        timer.resume()
    }
}
