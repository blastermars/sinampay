import AppKit

/// "Copy with background": the screenshot on a fiesta gradient, with room
/// around it, rounded corners and a soft shadow, ready for a post, a slide
/// or a chat. The gradient starts in the colour of the card's sipit.
enum Background {
    /// The second colour of the gradient, chosen to sit well with the first.
    static func partner(of sipit: NSColor) -> NSColor {
        switch sipit {
        case Palette.blue: Palette.pink
        case Palette.red: Palette.orange
        case Palette.yellow: Palette.orange
        case Palette.green: Palette.blue
        default: Palette.orange
        }
    }

    /// The space around the screenshot, in pixels.
    static func padding(width: Int, height: Int) -> Int {
        max(48, Int(Double(min(width, height)) * 0.08))
    }

    /// The image on its background, pixel for pixel: the canvas grows by the
    /// padding on every side and the screenshot is never scaled.
    static func render(_ image: CGImage, from: NSColor, to: NSColor) -> CGImage? {
        let w = image.width, h = image.height
        let pad = padding(width: w, height: h)
        let side = CGFloat(min(w, h))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w + 2 * pad, height: h + 2 * pad, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let gradient = CGGradient(colorsSpace: space,
                                        colors: [from.cgColor, to.cgColor] as CFArray, locations: [0, 1])
        else { return nil }

        // Corner to corner, from the top left.
        let canvas = CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height)
        ctx.drawLinearGradient(gradient, start: CGPoint(x: canvas.minX, y: canvas.maxY),
                               end: CGPoint(x: canvas.maxX, y: canvas.minY), options: [])

        // The shadow follows the image's own outline: a rounded rectangle for
        // a selection, the window's shape for a window capture.
        let photo = CGRect(x: pad, y: pad, width: w, height: h)
        let radius = max(12, side * 0.018)
        ctx.setShadow(offset: CGSize(width: 0, height: -CGFloat(pad) * 0.12), blur: CGFloat(pad) * 0.5,
                      color: CGColor(gray: 0, alpha: 0.35))
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        ctx.addPath(CGPath(roundedRect: photo, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.clip()
        ctx.draw(image, in: photo)
        ctx.endTransparencyLayer()
        return ctx.makeImage()
    }

    /// The file on its background as PNG, at the file's own resolution, so a
    /// Retina screenshot pastes at the size it was taken.
    static func png(of url: URL, sipit: NSColor) -> Data? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let result = render(image, from: sipit, to: partner(of: sipit)) else { return nil }
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let dpi = (props?[kCGImagePropertyDPIWidth] as? Double).flatMap { $0 > 0 ? $0 : nil } ?? 72
        let rep = NSBitmapImageRep(cgImage: result)
        rep.size = NSSize(width: Double(result.width) * 72 / dpi, height: Double(result.height) * 72 / dpi)
        return rep.representation(using: .png, properties: [:])
    }
}
