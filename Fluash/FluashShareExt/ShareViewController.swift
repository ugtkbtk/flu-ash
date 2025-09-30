import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private let appGroupIdentifier = "group.app.fluash"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        handleIncomingItems()
    }

    private func handleIncomingItems() {
        guard let extensionContext else { return }
        let providers = extensionContext.inputItems
            .compactMap { $0 as? NSExtensionItem }
            .flatMap { $0.attachments ?? [] }
        guard !providers.isEmpty else {
            extensionContext.completeRequest(returningItems: nil, completionHandler: nil)
            return
        }

        let dispatchGroup = DispatchGroup()
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) {
            dispatchGroup.enter()
            provider.loadItem(forTypeIdentifier: UTType.pdf.identifier, options: nil) { [weak self] item, _ in
                defer { dispatchGroup.leave() }
                guard let self else { return }
                if let url = item as? URL {
                    self.save(url: url)
                } else if let data = item as? Data {
                    self.save(data: data, suggestedName: provider.suggestedName ?? "Document.pdf")
                }
            }
        }

        dispatchGroup.notify(queue: .main) {
            extensionContext.completeRequest(returningItems: nil, completionHandler: nil)
        }
    }

    private func save(url: URL) {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) else { return }
        let inbox = container.appendingPathComponent("Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let destination = uniqueDestinationURL(in: inbox, filename: url.lastPathComponent)
        do {
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.copyItem(at: url, to: destination)
        } catch {
            // Ignore failures for MVP
        }
    }

    private func save(data: Data, suggestedName: String) {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) else { return }
        let inbox = container.appendingPathComponent("Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let destination = uniqueDestinationURL(in: inbox, filename: suggestedName)
        do {
            try data.write(to: destination)
        } catch {
            // Ignore failures
        }
    }

    private func uniqueDestinationURL(in directory: URL, filename: String) -> URL {
        let sanitized = filename.isEmpty ? "Document.pdf" : filename
        var destination = directory.appendingPathComponent(sanitized)
        if !FileManager.default.fileExists(atPath: destination.path) {
            return destination
        }
        let stem = destination.deletingPathExtension().lastPathComponent
        let ext = destination.pathExtension.isEmpty ? "pdf" : destination.pathExtension
        var counter = 1
        repeat {
            let candidate = directory.appendingPathComponent("\(stem)-\(counter).\(ext)")
            if !FileManager.default.fileExists(atPath: candidate.path) {
                destination = candidate
                break
            }
            counter += 1
        } while true
        return destination
    }
}
