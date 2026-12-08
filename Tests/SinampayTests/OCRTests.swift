import AppKit
import Testing
@testable import Sinampay

/// Copy Text reads the words in a picture.
struct OCRTests {
    private func picture(of text: String?) throws -> URL {
        let image = NSImage(size: NSSize(width: 600, height: 160), flipped: false) { r in
            NSColor.white.setFill()
            r.fill()
            if let text {
                NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 48, weight: .medium),
                                                              .foregroundColor: NSColor.black])
                    .draw(at: NSPoint(x: 30, y: 50))
            }
            return true
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("OCR \(UUID().uuidString).png")
        try #require(pngData(image)).write(to: url)
        return url
    }

    @Test func readsTheTextInAScreenshot() throws {
        let url = try picture(of: "Sinampay 2026")
        defer { try? FileManager.default.removeItem(at: url) }
        let text = try #require(OCR.text(in: url))
        #expect(text.contains("Sinampay"))
        #expect(text.contains("2026"))
    }

    @Test func aPictureWithoutTextGivesNothing() throws {
        let url = try picture(of: nil)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(OCR.text(in: url) == nil)
    }
}
