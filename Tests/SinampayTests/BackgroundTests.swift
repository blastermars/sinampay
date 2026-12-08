import AppKit
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import Sinampay

/// "Copy with background", drawn from a plain red stand-in for a screenshot.
struct BackgroundTests {
    private func solid(width: Int, height: Int) throws -> CGImage {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let ctx = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try #require(ctx.makeImage())
    }

    /// RGBA of one pixel, counted from the top left.
    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) throws -> [Int] {
        var data = [UInt8](repeating: 0, count: 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let ctx = try #require(CGContext(data: &data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                         space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        ctx.draw(image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
        return data.map(Int.init)
    }

    private func isRed(_ p: [Int]) -> Bool { p[0] > 230 && p[1] < 25 && p[2] < 25 }

    @Test func theScreenshotSitsUnscaledInTheMiddle() throws {
        let image = try solid(width: 300, height: 200)
        let pad = Background.padding(width: 300, height: 200)
        let out = try #require(Background.render(image, from: Palette.blue, to: Palette.pink))

        #expect(out.width == 300 + 2 * pad)
        #expect(out.height == 200 + 2 * pad)
        #expect(isRed(try pixel(out, pad + 150, pad + 100)))
        #expect(isRed(try pixel(out, pad + 150, pad + 2)))
    }

    @Test func theGradientStartsInTheSipitColour() throws {
        let out = try #require(Background.render(try solid(width: 300, height: 200), from: Palette.blue, to: Palette.pink))
        let corner = try pixel(out, 0, 0)
        // Palette.blue is 0, 56, 168.
        #expect(abs(corner[0] - 0) < 20 && abs(corner[1] - 56) < 20 && abs(corner[2] - 168) < 20)
        #expect(corner[3] == 255)
    }

    @Test func theCornersAreRounded() throws {
        let image = try solid(width: 300, height: 200)
        let pad = Background.padding(width: 300, height: 200)
        let out = try #require(Background.render(image, from: Palette.blue, to: Palette.pink))
        #expect(!isRed(try pixel(out, pad, pad)))
        #expect(isRed(try pixel(out, pad + 20, pad + 20)))
    }

    @Test func aRetinaScreenshotKeepsItsResolution() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("background-\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: url) }
        let dest = try #require(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(dest, try solid(width: 400, height: 240),
                                   [kCGImagePropertyDPIWidth: 144, kCGImagePropertyDPIHeight: 144] as CFDictionary)
        #expect(CGImageDestinationFinalize(dest))

        let png = try #require(Background.png(of: url, sipit: Palette.green))
        let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
        let props = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let pad = Background.padding(width: 400, height: 240)
        #expect(props[kCGImagePropertyPixelWidth] as? Int == 400 + 2 * pad)
        #expect(abs((props[kCGImagePropertyDPIWidth] as? Double ?? 0) - 144) < 1)
    }
}
