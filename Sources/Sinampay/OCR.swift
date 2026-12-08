import Foundation
import ImageIO
import Vision

/// The text in a screenshot, read on this Mac with Apple's Vision. Nothing
/// is sent anywhere.
enum OCR {
    /// The lines of text found, top to bottom, or nil when there are none.
    /// Slow on a big image: call it away from the main thread.
    static func text(in url: URL) -> String? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        do {
            try VNImageRequestHandler(cgImage: image).perform([request])
        } catch {
            log.error("Could not read text: \(error.localizedDescription, privacy: .public)")
            return nil
        }
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }
}
