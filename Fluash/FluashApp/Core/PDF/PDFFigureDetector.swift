import Foundation
import PDFKit
import UIKit

/// MVP detector that falls back to full-page render snapshots for figures.
final class PDFFigureDetector {
    func detectFigures(from url: URL) -> [Int: [UIImage]] {
        guard let document = PDFDocument(url: url) else { return [:] }
        var result: [Int: [UIImage]] = [:]
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            let bounds = page.bounds(for: .mediaBox)
            let scale: CGFloat = 2.0
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: bounds.width * scale, height: bounds.height * scale))
            let image = renderer.image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: renderer.format.bounds.size))
                context.cgContext.saveGState()
                context.cgContext.scaleBy(x: scale, y: scale)
                page.draw(with: .mediaBox, to: context.cgContext)
                context.cgContext.restoreGState()
            }
            result[index] = [image]
        }
        return result
    }
}
