import AppKit
import Quartz

/// Space over a card shows it large in the system Quick Look panel, as in
/// Finder. Space again, or Esc, puts it away.
@MainActor
final class QuickLook: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    static let shared = QuickLook()

    private(set) var url: URL?

    var isShowing: Bool { QLPreviewPanel.sharedPreviewPanelExists() && QLPreviewPanel.shared().isVisible }

    /// Shows the file, or puts the panel away if it already shows it.
    func toggle(_ url: URL) {
        guard let panel = QLPreviewPanel.shared() else { return }
        if panel.isVisible && self.url == url {
            panel.orderOut(nil)
            return
        }
        self.url = url
        // The panel looks for its controller from the active app, which is
        // the app delegate here: Sinampay has no window of its own.
        NSApp.activate(ignoringOtherApps: true)
        if panel.isVisible {
            panel.reloadData()
        } else {
            panel.makeKeyAndOrderFront(nil)
        }
    }

    nonisolated func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int {
        MainActor.assumeIsolated { url == nil ? 0 : 1 }
    }

    nonisolated func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> QLPreviewItem! {
        MainActor.assumeIsolated { url.map { $0 as NSURL } }
    }
}
