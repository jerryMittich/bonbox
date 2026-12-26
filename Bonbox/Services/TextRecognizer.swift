import UIKit
import Vision

/// Reads the text of a receipt on the device. Nothing is sent anywhere.
enum TextRecognizer {
    static func rows(in images: [UIImage]) async -> [String] {
        let pages = images.compactMap(\.cgImage)
        return await Task.detached(priority: .userInitiated) {
            pages.flatMap { ReceiptParser.rows(from: fragments(in: $0)) }
        }.value
    }

    private static func fragments(in image: CGImage) -> [ReceiptParser.Fragment] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Receipts are full of abbreviations, which correction would turn into wrong words.
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["de-DE", "it-IT", "en-US"]
        try? VNImageRequestHandler(cgImage: image, orientation: .up).perform([request])
        return (request.results ?? []).compactMap { observation in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            let box = observation.boundingBox
            // Vision counts from the bottom.
            return ReceiptParser.Fragment(text: text, box: CGRect(x: box.minX, y: 1 - box.maxY,
                                                                  width: box.width, height: box.height))
        }
    }
}
