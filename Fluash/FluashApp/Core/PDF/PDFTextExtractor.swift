import Foundation
import PDFKit

struct PDFPageContent {
    let pageIndex: Int
    let lines: [String]
}

final class PDFTextExtractor {
    func extract(from url: URL) -> [PDFPageContent] {
        guard let doc = PDFDocument(url: url) else { return [] }
        var pages: [PDFPageContent] = []
        for index in 0..<doc.pageCount {
            guard let page = doc.page(at: index), let attributed = page.attributedString else { continue }
            let text = attributed.string.replacingOccurrences(of: "\r", with: "\n")
            let lines = text.components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            pages.append(PDFPageContent(pageIndex: index, lines: lines))
        }
        return pages
    }
}
