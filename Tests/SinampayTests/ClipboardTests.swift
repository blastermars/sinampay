import Foundation
import Testing
@testable import Sinampay

/// Which copies hang and which are ignored.
struct ClipboardTests {
    @Test func copiesFromTerminalsAndPasswordAppsAreIgnoredByDefault() {
        for app in ["com.apple.Terminal", "com.googlecode.iterm2", "com.apple.Passwords"] {
            #expect(ClipboardWatcher.ignores(source: app, in: ClipboardWatcher.defaultIgnoredApps))
        }
    }

    @Test func otherAppsAndUnknownSourcesStillHang() {
        #expect(!ClipboardWatcher.ignores(source: "com.apple.Safari", in: ClipboardWatcher.defaultIgnoredApps))
        #expect(!ClipboardWatcher.ignores(source: nil, in: ClipboardWatcher.defaultIgnoredApps))
    }

    @Test func anEmptyListIgnoresNothing() {
        #expect(!ClipboardWatcher.ignores(source: "com.apple.Terminal", in: []))
    }
}
