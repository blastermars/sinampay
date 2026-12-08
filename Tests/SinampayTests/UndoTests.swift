import AppKit
import Testing
@testable import Sinampay

/// Undo, on a line of real files in a temporary folder. A file there belongs
/// to nobody, like a screenshot on the Desktop: letting it go leaves it in place.
@MainActor
@Suite final class UndoTests {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("SinampayTests-\(UUID().uuidString)", isDirectory: true)
    let line = Line()

    init() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        line.soundOn = false
        line.width = 1200
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    private func image(_ name: String) throws -> URL {
        let url = folder.appendingPathComponent(name).appendingPathExtension("png")
        let rep = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 8, pixelsHigh: 6, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        try #require(rep.representation(using: .png, properties: [:])).write(to: url)
        return url
    }

    private func hang(_ names: [String]) throws -> [UUID] {
        try names.map { try #require(line.hang(try image($0))) }
    }

    private var live: [UUID] { line.items.filter { !$0.falling }.map(\.id) }

    @Test func undoHangsACardBackWhereItWas() throws {
        let ids = try hang(["a", "b", "c"])
        line.beginSlide(ids[1], pointerX: 600)
        line.slide(ids[1], pointerX: 700)
        line.endSlide(ids[1])
        let spot = try #require(line.positions[ids[1]])

        line.discard(ids[1])
        #expect(live == [ids[0], ids[2]])

        line.undo()
        #expect(live == ids)
        #expect(line.positions[ids[1]] == spot)
        #expect(!line.canUndo)
    }

    @Test func undoBeforeTheFallEndsKeepsTheCard() async throws {
        let ids = try hang(["a"])
        line.discard(ids[0])
        line.undo()
        // The fall clears its card after 0.6 seconds; the card put back stays.
        try await Task.sleep(for: .milliseconds(800))
        #expect(live == ids)
        #expect(line.items.count == 1)
    }

    @Test func takeEverythingDownComesBackInOneStep() async throws {
        let ids = try hang(["a", "b", "c"])
        line.clear()
        try await Task.sleep(for: .milliseconds(400))
        #expect(live.isEmpty)

        line.undo()
        #expect(live == ids)
        #expect(!line.canUndo)
    }

    @Test func onlyTheLastTenLetGosComeBack() throws {
        line.maxItems = 20
        let ids = try hang((0..<12).map { "card \($0)" })
        for id in ids { line.discard(id) }

        var undone = 0
        while line.canUndo {
            line.undo()
            undone += 1
        }
        #expect(undone == Line.undoLimit)
        #expect(Set(live) == Set(ids.suffix(Line.undoLimit)))
    }

    /// A full line lets the oldest card fall off, and Undo brings it back to
    /// the front of the line. The line is still full, so the next oldest
    /// falls in its place, and that one can come back too.
    @Test func aCardThatFellOffAFullLineComesBack() throws {
        line.maxItems = 2
        let ids = try hang(["a", "b", "c"])
        #expect(live == [ids[1], ids[2]])
        #expect(line.canUndo)

        line.undo()
        #expect(live == [ids[0], ids[2]])
        #expect(line.canUndo)

        line.undo()
        #expect(live.contains(ids[1]))
        #expect(line.liveCount == 2)
    }

    /// Copying the same text twice moves the first note to the newest end
    /// instead of hanging a second one. Writes to the real Clipboard folder.
    @Test func copyingTheSameTextAgainMovesTheCard() throws {
        try FileManager.default.createDirectory(at: ClipboardWatcher.folder, withIntermediateDirectories: true)
        let first = ClipboardWatcher.folder.appendingPathComponent("Clip test \(UUID().uuidString).txt")
        let again = ClipboardWatcher.folder.appendingPathComponent("Clip test \(UUID().uuidString).txt")
        let text = "sipit \(UUID().uuidString)"
        try Data(text.utf8).write(to: first)
        try Data(text.utf8).write(to: again)
        defer {
            try? FileManager.default.removeItem(at: first)
            try? FileManager.default.removeItem(at: again)
        }
        let id = try #require(line.hang(first))
        let other = try hang(["other"])

        #expect(line.hang(again) == nil)
        #expect(!FileManager.default.fileExists(atPath: again.path))
        #expect(live == other + [id])
    }

    /// What was let go just before a quit can still come back after the
    /// next launch; what was let go long before cannot. The undo folder
    /// cleaned here is a temporary one, never the app's own.
    @Test func undoSurvivesARelaunchForTenMinutes() throws {
        let store = try #require(UserDefaults(suiteName: "SinampayTests-\(UUID().uuidString)"))
        let stash = folder.appendingPathComponent("Undo", isDirectory: true)
        try FileManager.default.createDirectory(at: stash, withIntermediateDirectories: true)
        let stray = stash.appendingPathComponent("stray.txt")
        try Data("old".utf8).write(to: stray)

        line.undoStore = store
        let ids = try hang(["a"])
        let url = try #require(line.items.first?.url)
        line.discard(ids[0])

        let soon = Line()
        soon.undoStore = store
        soon.restoreUndo(now: Date().addingTimeInterval(60), folder: stash)
        #expect(soon.canUndo)
        #expect(!FileManager.default.fileExists(atPath: stray.path))
        soon.undo()
        #expect(soon.items.map(\.url) == [url])

        let late = Line()
        late.undoStore = store
        late.restoreUndo(now: Date().addingTimeInterval(11 * 60), folder: stash)
        #expect(!late.canUndo)
    }

    /// A pinned card is passed over when a full line makes room.
    @Test func aPinnedCardNeverFallsOffAFullLine() throws {
        line.maxItems = 2
        let ids = try hang(["a", "b"])
        line.togglePin(ids[0])
        let c = try hang(["c"])
        #expect(live == [ids[0]] + c)
        #expect(line.isPinned(ids[0]))
    }

    /// Take everything down leaves pinned cards up.
    @Test func takeEverythingDownLeavesPinnedCards() async throws {
        let ids = try hang(["a", "b", "c"])
        line.togglePin(ids[1])
        line.clear()
        try await Task.sleep(for: .milliseconds(400))
        #expect(live == [ids[1]])
    }

    /// Keyboard numbers follow the cards as they hang, left to right, even
    /// after one is slid along the line.
    @Test func cardsAreNumberedLeftToRight() throws {
        let ids = try hang(["a", "b", "c"])
        #expect(line.card(numbered: 1) == ids[0])
        #expect(line.number(of: ids[2]) == 3)

        line.beginSlide(ids[2], pointerX: line.x(of: ids[2], width: line.width)!)
        line.slide(ids[2], pointerX: 0)
        line.endSlide(ids[2])
        #expect(line.card(numbered: 1) == ids[2])
        #expect(line.card(numbered: 4) == nil)
    }

    /// Old cards come down in one step that Undo brings back; pinned and
    /// recent ones stay.
    @Test func oldCardsComeDownByThemselves() throws {
        let ids = try hang(["old", "pinned", "new"])
        let weekAgo = Date().addingTimeInterval(-8 * 24 * 60 * 60)
        for id in ids.prefix(2) {
            let url = try #require(line.items.first { $0.id == id }?.url)
            try FileManager.default.setAttributes([.creationDate: weekAgo], ofItemAtPath: url.path)
        }
        line.togglePin(ids[1])

        line.expire(days: 0)
        #expect(live == ids)
        line.expire(days: 7)
        #expect(live == [ids[1], ids[2]])
        line.undo()
        #expect(live == ids)
    }

    /// Dropped files: images hang, anything else is skipped.
    @Test func onlyPicturesCanBeDroppedOnTheLine() {
        #expect(Line.canHang(URL(fileURLWithPath: "/tmp/photo.JPG")))
        #expect(Line.canHang(URL(fileURLWithPath: "/tmp/shot.png")))
        #expect(!Line.canHang(URL(fileURLWithPath: "/tmp/notes.pdf")))
        #expect(!Line.canHang(URL(string: "https://example.com/a.png")!))
    }

    @Test func aTrashedCardComesBackFromTheTrash() throws {
        let ids = try hang(["trashed"])
        let url = try #require(line.items.first?.url)
        line.trash(ids[0])
        #expect(!FileManager.default.fileExists(atPath: url.path))

        line.undo()
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(live == ids)
    }

    /// Clips used to be deleted outright when let go. Now they wait in the
    /// undo folder. This one test writes to the app's real Clipboard folder.
    @Test func aClipComesBackFromTheUndoFolder() throws {
        try FileManager.default.createDirectory(at: ClipboardWatcher.folder, withIntermediateDirectories: true)
        let clip = ClipboardWatcher.folder.appendingPathComponent("Clip test \(UUID().uuidString).txt")
        try Data("sipit".utf8).write(to: clip)
        defer { try? FileManager.default.removeItem(at: clip) }
        let id = try #require(line.hang(clip))

        line.discard(id)
        #expect(!FileManager.default.fileExists(atPath: clip.path))

        line.undo()
        #expect(FileManager.default.fileExists(atPath: clip.path))
        #expect(live == [id])
    }
}
