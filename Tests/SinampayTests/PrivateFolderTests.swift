import Foundation
import Testing
@testable import Sinampay

/// Clip folders: only you can open them, and Time Machine skips them.
struct PrivateFolderTests {
    private func mode(_ url: URL) throws -> Int {
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        return try #require(attrs[.posixPermissions] as? Int)
    }

    private func excluded(_ url: URL) throws -> Bool {
        var url = url
        url.removeAllCachedResourceValues()
        return try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup ?? false
    }

    @Test func newFolderIsPrivateAndOutOfBackups() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: base) }
        let folder = base.appendingPathComponent("Clipboard", isDirectory: true)

        try AppFolders.makePrivate(folder)

        #expect(try mode(folder) == 0o700)
        #expect(try excluded(folder))
    }

    /// A folder made by an earlier version, open to everyone, is tightened.
    @Test func existingFolderIsTightened() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o755])

        try AppFolders.makePrivate(folder)

        #expect(try mode(folder) == 0o700)
        #expect(try excluded(folder))
    }
}
