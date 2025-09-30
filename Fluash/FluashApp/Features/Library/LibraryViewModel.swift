import Foundation
import Combine

@MainActor
final class LibraryViewModel: ObservableObject {
    @Published private(set) var books: [Book] = []
    @Published private(set) var readingStates: [UUID: ReadingState] = [:]

    let settingsStore: SettingsStore

    private let persistence: Persistence
    private let importService: DocumentImportService

    init(persistence: Persistence = .shared,
         settingsStore: SettingsStore,
         importService: DocumentImportService = DocumentImportService()) {
        self.persistence = persistence
        self.settingsStore = settingsStore
        self.importService = importService
        load()
    }

    func load() {
        books = persistence.loadBooks().sorted(by: { ($0.lastOpenedAt ?? $0.createdAt) > ($1.lastOpenedAt ?? $1.createdAt) })
        readingStates = persistence.loadReadingStates()
    }

    func refreshImports() {
        let imported = importService.consumePendingImports(existingBooks: books)
        guard !imported.isEmpty else { return }
        books.append(contentsOf: imported)
        persistBooks()
    }

    func importDocuments(from urls: [URL]) {
        let imported = importService.importDocuments(at: urls, existingBooks: books)
        guard !imported.isEmpty else { return }
        books.append(contentsOf: imported)
        persistBooks()
    }

    func updateReadingState(_ state: ReadingState) {
        readingStates[state.bookId] = state
        persistence.saveReadingStates(readingStates)
    }

    func setLastOpened(_ book: Book) {
        guard let index = books.firstIndex(where: { $0.id == book.id }) else { return }
        books[index].lastOpenedAt = Date()
        persistBooks()
    }

    private func persistBooks() {
        persistence.saveBooks(books)
        load()
    }
}
