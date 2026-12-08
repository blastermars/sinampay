import AVFoundation
import Testing
@testable import Sinampay

/// Screen recordings hang with their first frame.
struct VideoTests {
    /// A one second, all orange movie.
    private func movie() async throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Screen Recording \(UUID().uuidString).mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 320, AVVideoHeightKey: 180,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 320, kCVPixelBufferHeightKey as String: 180,
        ])
        writer.add(input)
        #expect(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        for frame in 0..<30 {
            while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(5)) }
            let pool = try #require(adaptor.pixelBufferPool)
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            let pixels = try #require(buffer)
            CVPixelBufferLockBaseAddress(pixels, [])
            let base = try #require(CVPixelBufferGetBaseAddress(pixels)).assumingMemoryBound(to: UInt8.self)
            for i in stride(from: 0, to: CVPixelBufferGetBytesPerRow(pixels) * 180, by: 4) {
                base[i] = 0; base[i + 1] = 128; base[i + 2] = 255; base[i + 3] = 255
            }
            CVPixelBufferUnlockBaseAddress(pixels, [])
            adaptor.append(pixels, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: 30))
        }
        input.markAsFinished()
        await writer.finishWriting()
        #expect(writer.status == .completed)
        return url
    }

    @Test func aRecordingHangsWithItsFirstFrame() async throws {
        let url = try await movie()
        defer { try? FileManager.default.removeItem(at: url) }
        let thumb = try #require(makeThumbnail(url))
        #expect(thumb.size.width == 320)
        #expect(Line.canHang(url))
    }

    @Test func aRecordingStillBeingWrittenHasNoFrameYet() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Half \(UUID().uuidString).mov")
        try Data("not yet a movie".utf8).write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(makeThumbnail(url) == nil)
    }
}
