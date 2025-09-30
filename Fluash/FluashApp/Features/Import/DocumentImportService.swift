import Foundation
import PDFKit
import UniformTypeIdentifiers

/// Handles PDF intake from both the share extension and in-app document picker.
final class DocumentImportService: NSObject, ObservableObject {
    private let persistence: Persistence
    private let fileManager: FileManager

    init(persistence: Persistence = .shared, fileManager: FileManager = .default) {
        self.persistence = persistence
        self.fileManager = fileManager
    }

    /// Moves PDFs staged in the shared App Group inbox into the app's Documents directory.
    /// Returns `Book` models for any successfully imported files.
    func consumePendingImports(existingBooks: [Book]) -> [Book] {
        guard let stagedFolder = persistence.stagedImportsURL() else { return [] }
        guard let enumerator = fileManager.enumerator(at: stagedFolder, includingPropertiesForKeys: nil) else { return [] }

        var imported: [Book] = []
        let existingURLs: Set<URL> = Set(existingBooks.map { $0.fileURL })

        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension.lowercased() == "pdf" else { continue }
            let destination = uniqueDestinationURL(for: fileURL.lastPathComponent)
            do {
                if fileManager.fileExists(atPath: destination.path) {
                    try fileManager.removeItem(at: destination)
                }
                try fileManager.copyItem(at: fileURL, to: destination)
                try fileManager.removeItem(at: fileURL)
                if !existingURLs.contains(destination) {
                    let title = friendlyTitle(for: destination)
                    imported.append(Book(title: title, fileURL: destination))
                }
            } catch {
                // Silently skip failures for MVP
            }
        }
        return imported
    }

    /// Imports PDFs chosen via a document picker.
    func importDocuments(at urls: [URL], existingBooks: [Book]) -> [Book] {
        var imported: [Book] = []
        let existing = Set(existingBooks.map { $0.fileURL })
        for url in urls {
            guard url.startAccessingSecurityScopedResource() else { continue }
            defer { url.stopAccessingSecurityScopedResource() }
            guard url.pathExtension.lowercased() == "pdf" else { continue }
            let destination = uniqueDestinationURL(for: url.lastPathComponent)
            do {
                if fileManager.fileExists(atPath: destination.path) {
                    try fileManager.removeItem(at: destination)
                }
                try fileManager.copyItem(at: url, to: destination)
                if !existing.contains(destination) {
                    imported.append(Book(title: friendlyTitle(for: destination), fileURL: destination))
                }
            } catch {
                // Ignore failing files for now
            }
        }
        return imported
    }

    private func uniqueDestinationURL(for suggestedFilename: String) -> URL {
        let sanitized = suggestedFilename.isEmpty ? "Document.pdf" : suggestedFilename
        let baseURL = persistence.destinationURLForImportedFile(filename: sanitized)
        if !fileManager.fileExists(atPath: baseURL.path) {
            return baseURL
        }
        let stem = baseURL.deletingPathExtension().lastPathComponent
        let ext = baseURL.pathExtension.isEmpty ? "pdf" : baseURL.pathExtension
        var counter = 1
        while true {
            let candidateName = "\(stem)-\(counter).\(ext)"
            let candidate = persistence.destinationURLForImportedFile(filename: candidateName)
            if !fileManager.fileExists(atPath: candidate.path) {
                return candidate
            }
            counter += 1
        }
    }

    private func friendlyTitle(for url: URL) -> String {
        if let doc = PDFDocument(url: url), let docTitle = doc.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String, !docTitle.isEmpty {
            return docTitle
        }
        return url.deletingPathExtension().lastPathComponent
    }
}
