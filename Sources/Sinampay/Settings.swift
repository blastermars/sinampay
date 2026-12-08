import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Everything you can turn on or off, in one small window. The menu bar
/// keeps only the actions. Each setting is read from and written to the
/// app, so the window and the app can never disagree.
@MainActor
final class SettingsModel: ObservableObject {
    private weak var app: AppDelegate?

    init(app: AppDelegate) { self.app = app }

    /// A setting the window shows, read from the app and written back.
    private func binding<T>(_ get: @escaping (AppDelegate) -> T, _ set: @escaping (AppDelegate, T) -> Void,
                            fallback: T) -> Binding<T> {
        Binding(
            get: { [weak self] in self?.app.map(get) ?? fallback },
            set: { [weak self] value in
                guard let self, let app = self.app else { return }
                self.objectWillChange.send()
                set(app, value)
            })
    }

    var handleScreenshots: Binding<Bool> { binding({ _ in Inbox.isEnabled }, { $0.setInbox($1) }, fallback: false) }
    var editBeforeHanging: Binding<Bool> {
        binding({ _ in AppDelegate.markUpFirst }, { _, on in AppDelegate.markUpFirst = on }, fallback: false)
    }
    var hangCopies: Binding<Bool> { binding({ $0.clipboard?.isEnabled ?? true }, { $0.clipboard?.isEnabled = $1 }, fallback: true) }
    var sounds: Binding<Bool> { binding({ $0.line.soundOn }, { $0.line.soundOn = $1 }, fallback: true) }
    var banderitas: Binding<Bool> { binding({ $0.line.banderitasOn }, { $0.line.banderitasOn = $1 }, fallback: true) }
    var revealDelay: Binding<Double> {
        binding({ _ in AppDelegate.revealDelay }, { _, s in AppDelegate.revealDelay = s }, fallback: 0.1)
    }
    var shortcut: Binding<String> {
        binding({ _ in HotKey.chosen?.id ?? "" }, { app, id in
            HotKey.chosen = HotKey.presets.first { $0.id == id }
            app.registerHotKey()
        }, fallback: "")
    }
    var openAtLogin: Binding<Bool> {
        binding({ _ in AppDelegate.opensAtLogin }, { _, _ in AppDelegate.toggleLaunchAtLogin() }, fallback: false)
    }

    var expireDays: Binding<Int> { binding({ _ in Line.expireDays }, { _, d in Line.expireDays = d }, fallback: 0) }

    var shortcutTaken: Bool { HotKey.chosen != nil && app?.hotKeyIsRegistered == false }

    // MARK: Ignored apps

    /// Only apps on this Mac are listed. The others stay ignored, so a
    /// terminal installed later is ignored from the start.
    var ignoredApps: [String] {
        ClipboardWatcher.ignoredApps.filter { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
    }

    func removeIgnored(_ id: String) {
        objectWillChange.send()
        ClipboardWatcher.ignoredApps.removeAll { $0 == id }
    }

    func addIgnored() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = L("Ignore", fil: "Huwag pansinin", es: "Ignorar")
        guard panel.runModal() == .OK else { return }
        let ids = panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }
        objectWillChange.send()
        ClipboardWatcher.ignoredApps += ids.filter { !ClipboardWatcher.ignoredApps.contains($0) }
    }

    /// The app's name and icon, or the bare identifier when it is not
    /// installed on this Mac.
    static func describeApp(_ id: String) -> (name: String, icon: NSImage?) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return (id, nil) }
        let name = FileManager.default.displayName(atPath: url.path)
        return ((name as NSString).deletingPathExtension, NSWorkspace.shared.icon(forFile: url.path))
    }
}

struct SettingsView: View {
    @ObservedObject var model: SettingsModel

    var body: some View {
        Form {
            Section(L("Screenshots", fil: "Mga screenshot", es: "Capturas")) {
                Toggle(L("Handle screenshots", fil: "Asikasuhin ang mga screenshot", es: "Encargarse de las capturas"),
                       isOn: model.handleScreenshots)
                Text(L("Screenshots hang instantly and skip the Desktop",
                       fil: "Agad na isinasampay ang mga screenshot at hindi na dumadaan sa Desktop",
                       es: "Las capturas se cuelgan al instante y no pasan por el Escritorio"))
                    .font(.caption).foregroundStyle(.secondary)
                Toggle(L("Edit before hanging", fil: "I-edit bago isampay", es: "Editar antes de colgar"),
                       isOn: model.editBeforeHanging)
            }

            Section(L("Clipboard", fil: "Clipboard", es: "Portapapeles")) {
                Toggle(L("Hang what I copy", fil: "Isampay ang kinokopya ko", es: "Colgar lo que copio"),
                       isOn: model.hangCopies)
                Text(L("Passwords marked private by your password manager are never kept.",
                       fil: "Hindi kailanman itinatago ang mga password na minarkahang pribado ng iyong password manager.",
                       es: "Nunca se guardan las contraseñas que tu gestor marca como privadas."))
                    .font(.caption).foregroundStyle(.secondary)
                ignoredApps
            }

            Section(L("The line", fil: "Ang sampayan", es: "La cuerda")) {
                Picker(L("Show line from the menu bar", fil: "Ipakita mula sa menu bar", es: "Mostrar desde la barra de menús"),
                       selection: model.revealDelay) {
                    ForEach(AppDelegate.revealSpeeds, id: \.seconds) { speed in
                        Text(speed.title).tag(speed.seconds)
                    }
                }
                Picker(L("Shortcut", fil: "Shortcut", es: "Atajo"), selection: model.shortcut) {
                    ForEach(HotKey.presets, id: \.id) { preset in
                        Text(AppDelegate.describe(preset)).tag(preset.id)
                    }
                    Text(L("None", fil: "Wala", es: "Ninguno")).tag("")
                }
                if model.shortcutTaken, let preset = HotKey.chosen {
                    Text(L("\(AppDelegate.describe(preset)) is taken by another app",
                           fil: "Gamit na ng ibang app ang \(AppDelegate.describe(preset))",
                           es: "Otra app ya usa \(AppDelegate.describe(preset))"))
                        .font(.caption).foregroundStyle(.orange)
                }
                Picker(L("Take down cards older than", fil: "Hanguin ang mga mas luma sa", es: "Descolgar lo que tenga más de"),
                       selection: model.expireDays) {
                    Text(L("Never", fil: "Hindi kailanman", es: "Nunca")).tag(0)
                    Text(L("1 day", fil: "1 araw", es: "1 día")).tag(1)
                    Text(L("3 days", fil: "3 araw", es: "3 días")).tag(3)
                    Text(L("7 days", fil: "7 araw", es: "7 días")).tag(7)
                }
                Toggle(L("Sounds", fil: "Tunog", es: "Sonidos"), isOn: model.sounds)
                Toggle(L("Fiesta banderitas", fil: "Banderitas ng pista", es: "Banderitas de fiesta"), isOn: model.banderitas)
            }

            Section {
                Toggle(L("Open at login", fil: "Buksan pag-login", es: "Abrir al iniciar sesión"), isOn: model.openAtLogin)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var ignoredApps: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("Ignore copies from", fil: "Huwag isampay ang kinopya mula sa", es: "Ignorar lo copiado en"))
            ForEach(model.ignoredApps, id: \.self) { id in
                let app = SettingsModel.describeApp(id)
                HStack {
                    if let icon = app.icon {
                        Image(nsImage: icon).resizable().frame(width: 18, height: 18)
                    }
                    Text(app.name)
                    Spacer()
                    Button {
                        model.removeIgnored(id)
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                    .help(L("Remove", fil: "Alisin", es: "Quitar"))
                }
            }
            Button(L("Add App…", fil: "Magdagdag ng App…", es: "Añadir app…")) { model.addIgnored() }
        }
    }
}

/// The window itself: one, reused, brought to the front when asked for.
@MainActor
final class SettingsWindow {
    private var window: NSWindow?

    func show(app: AppDelegate) {
        if window == nil {
            let host = NSHostingController(rootView: SettingsView(model: SettingsModel(app: app)))
            let window = NSWindow(contentViewController: host)
            window.title = L("Sinampay Settings", fil: "Settings ng Sinampay", es: "Ajustes de Sinampay")
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
