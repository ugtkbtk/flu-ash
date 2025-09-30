import Foundation

final class Persistence {
    static let shared = Persistence()

    private let fileManager: FileManager
    private let appGroupIdentifier: String
    let documentsDirectory: URL
    let sharedContainerDirectory: URL?

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileManager: FileManager = .default, appGroupIdentifier: String = AppConstants.appGroupIdentifier) {
        self.fileManager = fileManager
        self.appGroupIdentifier = appGroupIdentifier
        self.documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.sharedContainerDirectory = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)

        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        decoder.dateDecodingStrategy = .iso8601
        encoder.dateEncodingStrategy = .iso8601

        ensureDirectoryExists(at: documentsDirectory)
        if let shared = sharedContainerDirectory {
            ensureDirectoryExists(at: shared.appendingPathComponent(AppConstants.importsInboxFolder, isDirectory: true))
        }
    }

    // MARK: - Books

    func loadBooks() -> [Book] {
        let url = documentsDirectory.appendingPathComponent(AppConstants.booksFilename)
        return loadValue(at: url, defaultValue: [])
    }

    func saveBooks(_ books: [Book]) {
        let url = documentsDirectory.appendingPathComponent(AppConstants.booksFilename)
        saveValue(books, at: url)
    }

    // MARK: - Reading State

    func loadReadingStates() -> [UUID: ReadingState] {
        let url = documentsDirectory.appendingPathComponent(AppConstants.readingStateFilename)
        let wrapped: [ReadingState] = loadValue(at: url, defaultValue: [])
        var dict: [UUID: ReadingState] = [:]
        for state in wrapped {
            dict[state.bookId] = state
        }
        return dict
    }

    func saveReadingStates(_ states: [UUID: ReadingState]) {
        let url = documentsDirectory.appendingPathComponent(AppConstants.readingStateFilename)
        let array = Array(states.values)
        saveValue(array, at: url)
    }

    // MARK: - Settings

    func loadSettings() -> Settings {
        let url = documentsDirectory.appendingPathComponent(AppConstants.settingsFilename)
        let settings: Settings? = loadOptional(at: url)
        return settings ?? .default
    }

    func saveSettings(_ settings: Settings) {
        let url = documentsDirectory.appendingPathComponent(AppConstants.settingsFilename)
        saveValue(settings, at: url)
    }

    // MARK: - Document Locations

    func destinationURLForImportedFile(filename: String) -> URL {
        return documentsDirectory.appendingPathComponent(filename)
    }

    func stagedImportsURL() -> URL? {
        sharedContainerDirectory?.appendingPathComponent(AppConstants.importsInboxFolder, isDirectory: true)
    }

    // MARK: - Helpers

    private func ensureDirectoryExists(at url: URL) {
        if !fileManager.fileExists(atPath: url.path) {
            try? fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }

    private func loadValue<T: Decodable>(at url: URL, defaultValue: T) -> T {
        guard fileManager.fileExists(atPath: url.path) else { return defaultValue }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try decoder.decode(T.self, from: data)
            return decoded
        } catch {
            return defaultValue
        }
    }

    private func loadOptional<T: Decodable>(at url: URL) -> T? {
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try decoder.decode(T.self, from: data)
        } catch {
            return nil
        }
    }

    private func saveValue<T: Encodable>(_ value: T, at url: URL) {
        do {
            let data = try encoder.encode(value)
            try data.write(to: url, options: .atomic)
        } catch {
            // For MVP we silently ignore, could log
        }
    }
}
