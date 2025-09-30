import Foundation

struct Book: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var fileURL: URL
    var createdAt: Date
    var lastOpenedAt: Date?

    init(id: UUID = UUID(), title: String, fileURL: URL, createdAt: Date = Date(), lastOpenedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.fileURL = fileURL
        self.createdAt = createdAt
        self.lastOpenedAt = lastOpenedAt
    }
}

struct ReadingState: Codable, Equatable {
    var bookId: UUID
    var tokenIndex: Int
    var wpm: Int
    var lastOpenedAt: Date
}

struct Settings: Codable, Equatable {
    var wpmDefault: Int
    var punctuationPauseMs: Int
    var dwellFigureMs: Int
    var dwellEquationMs: Int

    static let `default` = Settings(
        wpmDefault: 350,
        punctuationPauseMs: 320,
        dwellFigureMs: 2000,
        dwellEquationMs: 1600
    )
}
