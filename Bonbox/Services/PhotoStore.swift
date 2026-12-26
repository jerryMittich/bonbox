import PDFKit
import SwiftData
import UIKit

/// Receipt pictures as JPEG files in Application Support, which is part of the device backup.
/// Purchases only store the file names, so products from one receipt can share a picture.
enum PhotoStore {
    private static let maxSide: CGFloat = 2200
    private static let thumbnails = NSCache<NSString, UIImage>()

    static let folder: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        // Demo mode must never touch the real pictures.
        let url = base.appendingPathComponent(DemoMode.isActive ? "DemoReceipts" : "Receipts", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }()

    static func url(_ name: String) -> URL { folder.appendingPathComponent(name) }

    /// Upright and at most 2200 px on the long side: readable, but not several megabytes.
    static func prepared(_ image: UIImage) -> UIImage {
        let pixels = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        let factor = min(1, maxSide / max(pixels.width, pixels.height, 1))
        let size = CGSize(width: (pixels.width * factor).rounded(), height: (pixels.height * factor).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    static func save(_ image: UIImage) throws -> String {
        guard let data = image.jpegData(compressionQuality: 0.8) else { throw CocoaError(.fileWriteUnknown) }
        let name = UUID().uuidString + ".jpg"
        try data.write(to: url(name), options: .atomic)
        return name
    }

    static func thumbnail(_ name: String) -> UIImage? {
        if let cached = thumbnails.object(forKey: name as NSString) { return cached }
        guard let image = UIImage(contentsOfFile: url(name).path) else { return nil }
        let factor = min(1, 700 / max(image.size.width, 1))
        let small = image.preparingThumbnail(of: CGSize(width: image.size.width * factor,
                                                        height: image.size.height * factor)) ?? image
        thumbnails.setObject(small, forKey: name as NSString)
        return small
    }

    /// The pages of a PDF invoice as pictures (the first ten).
    static func pages(ofPDF url: URL) -> [UIImage] {
        guard let document = PDFDocument(url: url) else { return [] }
        return (0..<min(document.pageCount, 10)).compactMap { index in
            guard let page = document.page(at: index) else { return nil }
            let bounds = page.bounds(for: .cropBox)
            let factor = maxSide / max(bounds.width, bounds.height, 1)
            return page.thumbnail(of: CGSize(width: bounds.width * factor, height: bounds.height * factor), for: .cropBox)
        }
    }

    /// Deletes pictures that no purchase uses any more.
    static func deleteUnused(_ names: [String], in context: ModelContext) {
        // Without a complete list nothing is deleted.
        guard let purchases = try? context.fetch(FetchDescriptor<Purchase>()) else { return }
        let used = Set(purchases.flatMap(\.photos))
        for name in Set(names) where !used.contains(name) {
            try? FileManager.default.removeItem(at: url(name))
            thumbnails.removeObject(forKey: name as NSString)
        }
    }
}
