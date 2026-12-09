import AppKit
import UniformTypeIdentifiers

// MARK: - Configuration

/// One entry in the picker.
///
/// `name`     – display name, also used to locate `<name>.app` for the icon.
/// `bundleId` – optional; if set, the app is located by bundle identifier instead of by name.
/// `command`  – optional shell template for full control (e.g. terminals). `{dir}` is
///              replaced with the shell-quoted folder (or the selected folder, if exactly
///              one is selected); `{files}` with the shell-quoted selected items (or every
///              file in the folder, if nothing is selected).
///              When absent, the selection (or the folder) is opened with the app directly.
/// `enabled`  – when false, the entry stays in the list but is hidden from the picker.
/// `pinned`   – when true, the entry always appears at the start of the picker.
struct AppEntry: Codable {
    var name: String
    var bundleId: String?
    var command: String?
    var enabled: Bool
    var pinned: Bool

    init(name: String, bundleId: String? = nil, command: String? = nil,
         enabled: Bool = true, pinned: Bool = false) {
        self.name = name
        self.bundleId = bundleId
        self.command = command
        self.enabled = enabled
        self.pinned = pinned
    }

    enum CodingKeys: String, CodingKey { case name, bundleId, command, enabled, pinned }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        bundleId = try c.decodeIfPresent(String.self, forKey: .bundleId)
        command = try c.decodeIfPresent(String.self, forKey: .command)
        // Missing in older configs → treated as enabled.
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        pinned = try c.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
    }
}

struct Config: Codable {
    var apps: [AppEntry]
    var sortByFrequency: Bool

    init(apps: [AppEntry], sortByFrequency: Bool = true) {
        self.apps = apps
        self.sortByFrequency = sortByFrequency
    }

    enum CodingKeys: String, CodingKey { case apps, sortByFrequency }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        apps = try c.decode([AppEntry].self, forKey: .apps)
        sortByFrequency = try c.decodeIfPresent(Bool.self, forKey: .sortByFrequency) ?? true
    }
}

enum ConfigStore {
    static var directory: URL {
        FileManager.default
            .homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Switchyard", isDirectory: true)
    }

    static var fileURL: URL {
        directory.appendingPathComponent("apps.json")
    }

    static let defaults = Config(apps: [
        AppEntry(name: "Visual Studio Code", bundleId: "com.microsoft.VSCode", command: nil),
        AppEntry(name: "Terminal", bundleId: "com.apple.Terminal", command: nil),
        AppEntry(name: "Ghostty", bundleId: "com.mitchellh.ghostty",
                 command: "open -na Ghostty --args --working-directory={dir}"),
        AppEntry(name: "PyCharm", bundleId: "com.jetbrains.pycharm", command: nil),
        AppEntry(name: "IntelliJ IDEA", bundleId: "com.jetbrains.intellij", command: nil),
        AppEntry(name: "Xcode", bundleId: "com.apple.dt.Xcode", command: nil),
        AppEntry(name: "Zed", bundleId: "dev.zed.Zed", command: nil),
    ])

    /// Load config, creating a default file on first run.
    static func load() -> Config {
        let fm = FileManager.default
        if !fm.fileExists(atPath: fileURL.path) {
            write(defaults)
            return defaults
        }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(Config.self, from: data)
        } catch {
            NSLog("Switchyard: failed to read config (\(error)); using defaults")
            return defaults
        }
    }

    static func write(_ config: Config) {
        let fm = FileManager.default
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let data = try? encoder.encode(config) {
            try? data.write(to: fileURL)
        }
    }
}

// MARK: - Supported-apps catalog

enum SupportedApps {
    /// Apps Switchyard knows how to configure out of the box. The "Add installed…"
    /// button in Settings offers any of these that are installed and not already in
    /// the user's list.
    ///
    /// This is intentionally SEPARATE from `ConfigStore.defaults` (the first-run
    /// list) so the shipped catalog can be broad without bloating a new install.
    /// Extend it freely. Detection matches by `bundleId` first, then falls back to
    /// `<name>.app` in the standard Applications folders — so keep `name` equal to
    /// the app's on-disk file name, and a slightly wrong `bundleId` still resolves.
    static let catalog: [AppEntry] = [
        // Editors
        AppEntry(name: "Visual Studio Code", bundleId: "com.microsoft.VSCode"),
        AppEntry(name: "VSCodium", bundleId: "com.vscodium"),
        AppEntry(name: "Cursor", bundleId: "com.todesktop.230313mzl4w4u92"),
        AppEntry(name: "Zed", bundleId: "dev.zed.Zed"),
        AppEntry(name: "Sublime Text", bundleId: "com.sublimetext.4"),
        AppEntry(name: "Nova", bundleId: "com.panic.Nova"),
        AppEntry(name: "BBEdit", bundleId: "com.barebones.bbedit"),
        AppEntry(name: "TextMate", bundleId: "com.macromates.TextMate"),
        AppEntry(name: "MacVim", bundleId: "org.vim.MacVim"),

        // JetBrains IDEs
        AppEntry(name: "IntelliJ IDEA", bundleId: "com.jetbrains.intellij"),
        AppEntry(name: "IntelliJ IDEA CE", bundleId: "com.jetbrains.intellij.ce"),
        AppEntry(name: "PyCharm", bundleId: "com.jetbrains.pycharm"),
        AppEntry(name: "PyCharm CE", bundleId: "com.jetbrains.pycharm.ce"),
        AppEntry(name: "WebStorm", bundleId: "com.jetbrains.WebStorm"),
        AppEntry(name: "PhpStorm", bundleId: "com.jetbrains.PhpStorm"),
        AppEntry(name: "CLion", bundleId: "com.jetbrains.CLion"),
        AppEntry(name: "GoLand", bundleId: "com.jetbrains.goland"),
        AppEntry(name: "RubyMine", bundleId: "com.jetbrains.rubymine"),
        AppEntry(name: "Rider", bundleId: "com.jetbrains.rider"),
        AppEntry(name: "DataGrip", bundleId: "com.jetbrains.datagrip"),
        AppEntry(name: "RustRover", bundleId: "com.jetbrains.rustrover"),
        AppEntry(name: "Android Studio", bundleId: "com.google.android.studio"),
        AppEntry(name: "Xcode", bundleId: "com.apple.dt.Xcode"),

        // Terminals
        AppEntry(name: "Terminal", bundleId: "com.apple.Terminal"),
        AppEntry(name: "iTerm", bundleId: "com.googlecode.iterm2"),
        AppEntry(name: "Ghostty", bundleId: "com.mitchellh.ghostty",
                 command: "open -na Ghostty --args --working-directory={dir}"),
        AppEntry(name: "kitty", bundleId: "net.kovidgoyal.kitty",
                 command: "open -na kitty --args --directory {dir}"),
        AppEntry(name: "Alacritty", bundleId: "org.alacritty",
                 command: "open -na Alacritty --args --working-directory {dir}"),
        AppEntry(name: "WezTerm", bundleId: "com.github.wez.wezterm",
                 command: "open -na WezTerm --args start --cwd {dir}"),
        AppEntry(name: "Warp", bundleId: "dev.warp.Warp-Stable"),

        // Git clients
        AppEntry(name: "GitHub Desktop", bundleId: "com.github.GitHubClient"),

        // Utilities
        AppEntry(name: "Preview", bundleId: "com.apple.Preview",
                 command: "open -a Preview {files}"),
    ]
}

// MARK: - Resolving apps to on-disk URLs

enum AppLocator {
    /// Resolve an entry to its application bundle URL (for launching + icon), if installed.
    static func url(for entry: AppEntry) -> URL? {
        let ws = NSWorkspace.shared
        if let bid = entry.bundleId,
           let url = ws.urlForApplication(withBundleIdentifier: bid) {
            return url
        }
        // Fall back to locating `<name>.app` in the standard app folders.
        let candidates = [
            "/Applications", "/System/Applications",
            NSString(string: "~/Applications").expandingTildeInPath,
        ]
        for base in candidates {
            let path = "\(base)/\(entry.name).app"
            if FileManager.default.fileExists(atPath: path) {
                return URL(fileURLWithPath: path)
            }
        }
        return nil
    }
}

// MARK: - Finding the current Finder folder

struct FinderTarget {
    let folder: String
    let selection: [String]

    static func current() -> FinderTarget {
        let source = """
        tell application "Finder"
            set out to {POSIX path of (path to home folder)}
            try
                if (count of Finder windows) > 0 then
                    set out to {POSIX path of (target of front Finder window as alias)}
                    repeat with f in (selection as alias list)
                        set end of out to POSIX path of f
                    end repeat
                end if
            end try
            return out
        end tell
        """
        var error: NSDictionary?
        if let result = NSAppleScript(source: source)?.executeAndReturnError(&error) {
            let paths = (0..<result.numberOfItems).compactMap { result.atIndex($0 + 1)?.stringValue }
            if let folder = paths.first {
                return FinderTarget(folder: folder, selection: Array(paths.dropFirst()))
            }
        }
        if let error { NSLog("Switchyard: AppleScript error \(error)") }
        return FinderTarget(folder: FileManager.default.homeDirectoryForCurrentUser.path, selection: [])
    }

    var directory: String {
        var isDir: ObjCBool = false
        if selection.count == 1,
           FileManager.default.fileExists(atPath: selection[0], isDirectory: &isDir), isDir.boolValue {
            return selection[0]
        }
        return folder
    }

    var items: [String] { selection.isEmpty ? [folder] : selection }

    var files: [String] {
        if !selection.isEmpty { return selection }
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: URL(fileURLWithPath: folder, isDirectory: true),
            includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])) ?? []
        return contents
            .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
            .map(\.path)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var displayName: String {
        switch selection.count {
        case 0: return (folder as NSString).lastPathComponent
        case 1: return (selection[0] as NSString).lastPathComponent
        default: return "\(selection.count) items"
        }
    }
}

// MARK: - Launching

enum Launcher {
    static func open(_ target: FinderTarget, with entry: AppEntry, appURL: URL?) {
        if let template = entry.command, !template.isEmpty {
            var command = template.replacingOccurrences(of: "{dir}", with: quote(target.directory))
            if command.contains("{files}") {
                command = command.replacingOccurrences(
                    of: "{files}", with: target.files.map(quote).joined(separator: " "))
            }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", command]
            do {
                try process.run()
            } catch {
                NSLog("Switchyard: command failed (\(error))")
            }
            return
        }

        guard let appURL else {
            NSLog("Switchyard: could not locate app '\(entry.name)'")
            return
        }
        let urls = target.items.map { URL(fileURLWithPath: $0) }
        NSWorkspace.shared.open(urls, withApplicationAt: appURL, configuration: NSWorkspace.OpenConfiguration())
    }

    private static func quote(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

struct PickerAction {
    let title: String
    let key: String
    let run: (FinderTarget) -> Void

    static let builtIn = [
        PickerAction(title: "Copy Path", key: "c") { target in
            let paths = target.items.map { URL(fileURLWithPath: $0).path }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(paths.joined(separator: "\n"), forType: .string)
        },
        PickerAction(title: "Open in Terminal", key: "t") { target in
            guard let terminal = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal")
            else { return }
            NSWorkspace.shared.open([URL(fileURLWithPath: target.directory, isDirectory: true)],
                                    withApplicationAt: terminal,
                                    configuration: NSWorkspace.OpenConfiguration())
        },
    ]
}

enum Usage {
    private static let key = "useCount"

    static func record(_ entry: AppEntry) {
        var counts = UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:]
        counts[entry.name, default: 0] += 1
        UserDefaults.standard.set(counts, forKey: key)
    }

    static func ordered(_ entries: [AppEntry], byFrequency: Bool) -> [AppEntry] {
        let counts = byFrequency ? UserDefaults.standard.dictionary(forKey: key) as? [String: Int] ?? [:] : [:]
        return entries.enumerated()
            .sorted { a, b in
                if a.element.pinned != b.element.pinned { return a.element.pinned }
                let ca = counts[a.element.name] ?? 0, cb = counts[b.element.name] ?? 0
                return ca != cb ? ca > cb : a.offset < b.offset
            }
            .map(\.element)
    }
}

// MARK: - Picker UI

final class PickerPanel: NSPanel {
    var onKeyDown: ((NSEvent) -> Bool)?

    override var canBecomeKey: Bool { true }

    override func keyDown(with event: NSEvent) {
        if onKeyDown?(event) == true { return }
        super.keyDown(with: event)
    }
}

final class ActionRow: NSView {
    private let onClick: () -> Void

    init(title: String, key: String, width: CGFloat, height: CGFloat, onClick: @escaping () -> Void) {
        self.onClick = onClick
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: height))
        wantsLayer = true
        layer?.cornerRadius = 6

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 13)
        label.frame = NSRect(x: 10, y: (height - 17) / 2, width: width - 50, height: 17)
        addSubview(label)

        let shortcut = NSTextField(labelWithString: key.uppercased())
        shortcut.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        shortcut.textColor = .tertiaryLabelColor
        shortcut.alignment = .right
        shortcut.frame = NSRect(x: width - 40, y: (height - 15) / 2, width: 30, height: 15)
        addSubview(shortcut)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onClick() }
    }
}

final class AppController: NSObject, NSApplicationDelegate {
    private var panel: PickerPanel?
    private var target = FinderTarget(folder: "", selection: [])
    private var entries: [(entry: AppEntry, url: URL?)] = []
    private let actions = PickerAction.builtIn
    private var tiles: [NSView] = []
    private var rows: [NSView] = []
    private var highlighted = 0
    private var lastTile = 0
    private var typed = ""
    private var lastTypedAt: TimeInterval = 0

    private let config = ConfigStore.load()
    private var launched = false
    private var serviceTarget: FinderTarget?
    private var settingsController: SettingsWindowController?
    private var showingSettings = false

    private let tileSize: CGFloat = 92
    private let iconSize: CGFloat = 56
    private let padding: CGFloat = 16
    private let spacing: CGFloat = 8
    private let rowHeight: CGFloat = 26
    private let minWidth: CGFloat = 260

    func applicationDidFinishLaunching(_ notification: Notification) {
        launched = true

        // Hold ⌥ Option while clicking the toolbar button (or pass --settings) to
        // jump straight to Settings.
        if NSEvent.modifierFlags.contains(.option) || CommandLine.arguments.contains("--settings") {
            openSettings()
            return
        }

        showPicker(for: serviceTarget ?? FinderTarget.current())
    }

    @objc func openInSwitchyard(_ pboard: NSPasteboard, userData: String?,
                                error: AutoreleasingUnsafeMutablePointer<NSString>) {
        let urls = pboard.readObjects(forClasses: [NSURL.self],
                                      options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        guard let first = urls.first, !showingSettings else { return }
        let target: FinderTarget
        if urls.count == 1, first.hasDirectoryPath {
            target = FinderTarget(folder: first.path, selection: [])
        } else {
            target = FinderTarget(folder: first.deletingLastPathComponent().path, selection: urls.map(\.path))
        }
        guard launched else {
            serviceTarget = target
            return
        }
        replacePicker(with: target)
    }

    @objc func openFinderWindowInSwitchyard(_ pboard: NSPasteboard, userData: String?,
                                            error: AutoreleasingUnsafeMutablePointer<NSString>) {
        guard launched, !showingSettings else { return }
        DispatchQueue.main.async { [weak self] in
            self?.replacePicker(with: FinderTarget.current())
        }
    }

    private func replacePicker(with target: FinderTarget) {
        panel?.delegate = nil
        panel?.orderOut(nil)
        showPicker(for: target)
    }

    private func showPicker(for target: FinderTarget) {
        self.target = target
        let enabled = config.apps.filter(\.enabled)
        let ordered = Usage.ordered(enabled, byFrequency: config.sortByFrequency)

        // Only show apps that are actually installed (or use a custom command).
        entries = ordered.compactMap { entry in
            let url = AppLocator.url(for: entry)
            if url == nil && (entry.command?.isEmpty ?? true) { return nil }
            return (entry, url)
        }

        // Nothing to show (no apps configured / none installed): go to Settings
        // rather than dead-ending with an alert.
        guard !entries.isEmpty else {
            openSettings()
            return
        }

        let panel = buildPanel()
        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    private func buildPanel() -> PickerPanel {
        tiles = []
        rows = []
        highlighted = 0
        lastTile = 0

        let count = entries.count
        let gridWidth = CGFloat(count) * tileSize + CGFloat(count - 1) * spacing
        let contentWidth = max(padding * 2 + gridWidth, minWidth)
        let titleHeight: CGFloat = 34
        let actionsHeight = CGFloat(actions.count) * rowHeight + spacing
        let contentHeight = padding * 2 + tileSize + titleHeight + actionsHeight

        let panel = PickerPanel(
            contentRect: NSRect(x: 0, y: 0, width: contentWidth, height: contentHeight),
            styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered, defer: false)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.onKeyDown = { [weak self] in self?.handleKey($0) ?? false }
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true

        let root = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: contentWidth, height: contentHeight))
        root.material = .popover
        root.blendingMode = .behindWindow
        root.state = .active
        panel.contentView = root

        // Folder label (inset on the right so it never sits under the gear)
        let label = NSTextField(labelWithString: "Open “\(target.displayName)” in…")
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        label.frame = NSRect(x: padding + 20, y: contentHeight - titleHeight + 4,
                             width: contentWidth - (padding + 20) * 2, height: 18)
        label.lineBreakMode = .byTruncatingMiddle
        root.addSubview(label)

        // Gear → Settings, tucked in the top-right corner.
        let gear = NSButton(frame: NSRect(x: contentWidth - 26, y: contentHeight - 26, width: 18, height: 18))
        gear.isBordered = false
        gear.bezelStyle = .regularSquare
        gear.title = ""
        gear.imagePosition = .imageOnly
        gear.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings")
        gear.contentTintColor = .secondaryLabelColor
        gear.toolTip = "Settings"
        gear.refusesFirstResponder = true
        gear.target = self
        gear.action = #selector(openSettingsFromPicker)
        root.addSubview(gear)

        // App tiles
        let gridX = (contentWidth - gridWidth) / 2
        let gridY = padding + actionsHeight
        for (index, item) in entries.enumerated() {
            let x = gridX + CGFloat(index) * (tileSize + spacing)
            let tile = makeTile(for: item, index: index)
            tile.frame = NSRect(x: x, y: gridY, width: tileSize, height: tileSize)
            root.addSubview(tile)
            tiles.append(tile)

            if index < 9 {
                let badge = NSTextField(labelWithString: "\(index + 1)")
                badge.font = .monospacedDigitSystemFont(ofSize: 10, weight: .medium)
                badge.textColor = .tertiaryLabelColor
                badge.frame = NSRect(x: x + 6, y: gridY + tileSize - 16, width: 12, height: 14)
                root.addSubview(badge)
            }
        }

        for (index, action) in actions.enumerated() {
            let row = ActionRow(title: action.title, key: action.key,
                                width: contentWidth - padding * 2, height: rowHeight) { [weak self] in
                self?.run(action)
            }
            row.setFrameOrigin(NSPoint(x: padding, y: padding + CGFloat(actions.count - 1 - index) * rowHeight))
            root.addSubview(row)
            rows.append(row)
        }
        updateHighlight()

        centerNearMouse(panel, size: NSSize(width: contentWidth, height: contentHeight))
        return panel
    }

    private func makeTile(for item: (entry: AppEntry, url: URL?), index: Int) -> NSView {
        let button = NSButton(frame: .zero)
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.title = ""
        button.imagePosition = .imageOnly
        button.refusesFirstResponder = true
        button.target = self
        button.action = #selector(pick(_:))
        button.tag = index
        button.toolTip = index < 9 ? "\(item.entry.name) (\(index + 1))" : item.entry.name

        let icon: NSImage
        if let url = item.url {
            icon = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            icon = NSWorkspace.shared.icon(for: .applicationBundle)
        }
        icon.size = NSSize(width: iconSize, height: iconSize)
        button.image = icon

        let name = NSTextField(labelWithString: item.entry.name)
        name.font = .systemFont(ofSize: 11)
        name.textColor = .labelColor
        name.alignment = .center
        name.lineBreakMode = .byTruncatingTail
        name.maximumNumberOfLines = 1

        let stack = NSStackView(views: [button, name])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 4
        stack.frame = NSRect(x: 0, y: 0, width: tileSize, height: tileSize)
        stack.wantsLayer = true
        stack.layer?.cornerRadius = 10
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: iconSize).isActive = true
        button.heightAnchor.constraint(equalToConstant: iconSize).isActive = true
        name.widthAnchor.constraint(equalToConstant: tileSize).isActive = true
        return stack
    }

    private func updateHighlight() {
        for (index, view) in (tiles + rows).enumerated() {
            view.layer?.backgroundColor = index == highlighted
                ? NSColor.controlAccentColor.withAlphaComponent(0.25).cgColor
                : nil
        }
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        let onTile = highlighted < tiles.count
        switch event.keyCode {
        case 53:
            NSApp.terminate(nil)
            return true
        case 36, 76:
            activate(highlighted)
            return true
        case 123:
            if onTile { highlight(max(highlighted - 1, 0)) }
            return true
        case 124:
            if onTile { highlight(min(highlighted + 1, tiles.count - 1)) }
            return true
        case 125:
            highlight(onTile ? tiles.count : min(highlighted + 1, tiles.count + rows.count - 1))
            return true
        case 126:
            if !onTile { highlight(highlighted == tiles.count ? lastTile : highlighted - 1) }
            return true
        default:
            break
        }
        guard event.modifierFlags.intersection([.command, .control]).isEmpty,
              let chars = event.charactersIgnoringModifiers?.lowercased(), !chars.isEmpty else {
            return false
        }
        if let digit = Int(chars), (1...min(9, entries.count)).contains(digit) {
            launch(digit - 1)
            return true
        }
        if let action = actions.first(where: { $0.key == chars }) {
            run(action)
            return true
        }
        if event.timestamp - lastTypedAt > 1 { typed = "" }
        lastTypedAt = event.timestamp
        typed += chars
        let names = entries.map { $0.entry.name.lowercased() }
        if let match = names.firstIndex(where: { $0.hasPrefix(typed) })
            ?? names.firstIndex(where: { $0.contains(typed) }) {
            highlight(match)
        }
        return true
    }

    private func highlight(_ index: Int) {
        highlighted = index
        if index < tiles.count { lastTile = index }
        updateHighlight()
    }

    private func centerNearMouse(_ panel: NSPanel, size: NSSize) {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
            ?? NSScreen.main
        guard let visible = screen?.visibleFrame else {
            panel.center()
            return
        }
        var origin = NSPoint(x: mouse.x - size.width / 2, y: mouse.y - size.height / 2)
        origin.x = min(max(origin.x, visible.minX + 8), visible.maxX - size.width - 8)
        origin.y = min(max(origin.y, visible.minY + 8), visible.maxY - size.height - 8)
        panel.setFrameOrigin(origin)
    }

    @objc private func pick(_ sender: NSButton) {
        launch(sender.tag)
    }

    private func activate(_ index: Int) {
        if index < tiles.count {
            launch(index)
        } else {
            run(actions[index - tiles.count])
        }
    }

    private func launch(_ index: Int) {
        let item = entries[index]
        Usage.record(item.entry)
        Launcher.open(target, with: item.entry, appURL: item.url)
        NSApp.terminate(nil)
    }

    private func run(_ action: PickerAction) {
        action.run(target)
        NSApp.terminate(nil)
    }

    @objc private func openSettingsFromPicker() {
        openSettings()
    }

    /// Show the Settings window. Closing it saves and quits (the app is one-shot).
    private func openSettings() {
        showingSettings = true
        panel?.orderOut(nil)

        // Promote to a regular app so Settings behaves like a normal, focusable window.
        NSApp.setActivationPolicy(.regular)

        let controller = SettingsWindowController(config: config) { updated in
            ConfigStore.write(updated)
            NSApp.terminate(nil)
        }
        settingsController = controller
        NSApp.activate(ignoringOtherApps: true)
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }
}

extension AppController: NSWindowDelegate {
    // Dismiss the picker when the user clicks elsewhere — but not while Settings is up.
    func windowDidResignKey(_ notification: Notification) {
        if showingSettings { return }
        NSApp.terminate(nil)
    }
}

// MARK: - Settings window

final class SettingsWindowController: NSWindowController {
    private var apps: [AppEntry]
    private var sortByFrequency: Bool
    private let onClose: (Config) -> Void

    private var tableView: NSTableView!
    private var nameField: NSTextField!
    private var bundleField: NSTextField!
    private var commandField: NSTextField!
    private var removeButton: NSButton!
    private var upButton: NSButton!
    private var downButton: NSButton!

    init(config: Config, onClose: @escaping (Config) -> Void) {
        self.apps = config.apps
        self.sortByFrequency = config.sortByFrequency
        self.onClose = onClose
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 400),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Switchyard Settings"
        window.center()
        super.init(window: window)
        window.delegate = self
        buildUI()
        selectRow(apps.isEmpty ? -1 : 0)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    // MARK: UI

    private func buildUI() {
        guard let content = window?.contentView else { return }

        // App list.
        let scroll = NSScrollView(frame: NSRect(x: 20, y: 96, width: 250, height: 284))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        scroll.autohidesScrollers = true

        let table = NSTableView(frame: scroll.bounds)
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("app"))
        column.width = 230
        table.addTableColumn(column)
        table.headerView = nil
        table.rowHeight = 30
        table.dataSource = self
        table.delegate = self
        table.doubleAction = nil
        scroll.documentView = table
        content.addSubview(scroll)
        tableView = table

        // List toolbar: add / remove / move up / move down — sits just under the list.
        let addButton = squareButton("plus", action: #selector(addApp))
        addButton.frame = NSRect(x: 20, y: 64, width: 28, height: 24)
        addButton.toolTip = "Add a new entry"
        content.addSubview(addButton)

        removeButton = squareButton("minus", action: #selector(removeApp))
        removeButton.frame = NSRect(x: 50, y: 64, width: 28, height: 24)
        removeButton.toolTip = "Remove selected"
        content.addSubview(removeButton)

        upButton = squareButton("chevron.up", action: #selector(moveRowUp))
        upButton.frame = NSRect(x: 88, y: 64, width: 28, height: 24)
        upButton.toolTip = "Move up"
        content.addSubview(upButton)

        downButton = squareButton("chevron.down", action: #selector(moveRowDown))
        downButton.frame = NSRect(x: 118, y: 64, width: 28, height: 24)
        downButton.toolTip = "Move down"
        content.addSubview(downButton)

        let detect = NSButton(title: "Add installed…", target: self, action: #selector(addSupportedApps))
        detect.bezelStyle = .rounded
        detect.frame = NSRect(x: 156, y: 62, width: 130, height: 26)
        detect.toolTip = "Detect installed supported apps and add any missing from your list."
        content.addSubview(detect)

        // Detail form.
        let formX: CGFloat = 292
        let formW: CGFloat = 308
        nameField = addFormRow(to: content, label: "Name", x: formX, y: 336, width: formW,
                               action: #selector(fieldChanged(_:)))

        // Bundle ID row leaves space for a Browse… button.
        let browseW: CGFloat = 84
        bundleField = addFormRow(to: content, label: "Bundle ID", x: formX, y: 282,
                                 width: formW - browseW - 8, action: #selector(fieldChanged(_:)))
        bundleField.placeholderString = "e.g. com.microsoft.VSCode"
        let browse = NSButton(title: "Browse…", target: self, action: #selector(browseForApp))
        browse.bezelStyle = .rounded
        browse.frame = NSRect(x: formX + formW - browseW, y: 280, width: browseW, height: 24)
        browse.toolTip = "Pick an application to fill in the bundle ID"
        content.addSubview(browse)

        commandField = addFormRow(to: content, label: "Command (optional)", x: formX, y: 228, width: formW,
                                  action: #selector(fieldChanged(_:)))
        commandField.placeholderString = "leave blank to just open the folder"

        let help = NSTextField(wrappingLabelWithString:
            "Command overrides the default open. Placeholders (shell-quoted automatically):\n" +
            "{dir} – the folder, or the selected folder\n" +
            "{files} – the selected items, or every file in the folder\n" +
            "Example: open -na Ghostty --args --working-directory={dir}")
        help.font = .systemFont(ofSize: 10)
        help.textColor = .tertiaryLabelColor
        help.frame = NSRect(x: formX, y: 136, width: formW, height: 70)
        content.addSubview(help)

        // Done.
        let done = NSButton(title: "Done", target: self, action: #selector(done))
        done.bezelStyle = .rounded
        done.keyEquivalent = "\r"
        done.frame = NSRect(x: 512, y: 20, width: 88, height: 32)
        content.addSubview(done)

        let reveal = NSButton(title: "Reveal config file", target: self, action: #selector(revealConfig))
        reveal.bezelStyle = .rounded
        reveal.frame = NSRect(x: 20, y: 18, width: 160, height: 30)
        content.addSubview(reveal)

        let frequency = NSButton(checkboxWithTitle: "Order apps by how often they're used",
                                 target: self, action: #selector(toggleSortByFrequency(_:)))
        frequency.state = sortByFrequency ? .on : .off
        frequency.frame = NSRect(x: 196, y: 24, width: 300, height: 20)
        content.addSubview(frequency)
    }

    private func squareButton(_ symbol: String, action: Selector) -> NSButton {
        let b = NSButton(title: "", target: self, action: action)
        b.bezelStyle = .smallSquare
        b.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        b.imagePosition = .imageOnly
        return b
    }

    private func addFormRow(to parent: NSView, label: String, x: CGFloat, y: CGFloat,
                            width: CGFloat, action: Selector) -> NSTextField {
        let caption = NSTextField(labelWithString: label)
        caption.font = .systemFont(ofSize: 11, weight: .medium)
        caption.textColor = .secondaryLabelColor
        caption.frame = NSRect(x: x, y: y + 22, width: width, height: 16)
        parent.addSubview(caption)

        let field = NSTextField(frame: NSRect(x: x, y: y, width: width, height: 22))
        field.font = .systemFont(ofSize: 12)
        field.target = self
        field.action = action                // fires on Enter / focus change
        field.delegate = self                // fires on each keystroke
        parent.addSubview(field)
        return field
    }

    // MARK: Selection / editing

    private var selected: Int { tableView.selectedRow }

    private func selectRow(_ row: Int) {
        if row >= 0 && row < apps.count {
            tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        }
        syncForm()
    }

    private func syncForm() {
        let i = selected
        let hasSel = i >= 0 && i < apps.count
        for f in [nameField, bundleField, commandField] { f?.isEnabled = hasSel }
        removeButton.isEnabled = hasSel
        upButton.isEnabled = hasSel && i > 0
        downButton.isEnabled = hasSel && i < apps.count - 1
        guard hasSel else {
            nameField.stringValue = ""; bundleField.stringValue = ""; commandField.stringValue = ""
            return
        }
        let a = apps[i]
        nameField.stringValue = a.name
        bundleField.stringValue = a.bundleId ?? ""
        commandField.stringValue = a.command ?? ""
    }

    private func commit() {
        let i = selected
        guard i >= 0 && i < apps.count else { return }
        func trimmed(_ s: String) -> String? {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        apps[i].name = nameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        apps[i].bundleId = trimmed(bundleField.stringValue)
        apps[i].command = trimmed(commandField.stringValue)
        tableView.reloadData(forRowIndexes: IndexSet(integer: i),
                             columnIndexes: IndexSet(integer: 0))
    }

    // MARK: Actions

    @objc private func fieldChanged(_ sender: Any?) { commit() }

    @objc private func toggleSortByFrequency(_ sender: NSButton) {
        sortByFrequency = sender.state == .on
    }

    @objc private func addApp() {
        commit()
        // Add a blank entry and let the user type/paste or use Browse…
        apps.append(AppEntry(name: "New App", bundleId: nil, command: nil))
        tableView.reloadData()
        selectRow(apps.count - 1)
        nameField.stringValue = ""
        commit()
        window?.makeFirstResponder(nameField)
    }

    /// Fill the Bundle ID (and Name, if empty) from a chosen application.
    @objc private func browseForApp() {
        guard selected >= 0 else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "Choose"
        panel.beginSheetModal(for: window!) { [weak self] resp in
            guard let self, resp == .OK, let url = panel.url else { return }
            if let bid = Bundle(url: url)?.bundleIdentifier {
                self.bundleField.stringValue = bid
            }
            if self.nameField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                self.nameField.stringValue = url.deletingPathExtension().lastPathComponent
            }
            self.commit()
        }
    }

    @objc private func removeApp() {
        let i = selected
        guard i >= 0 && i < apps.count else { return }
        let name = apps[i].name.isEmpty ? "this entry" : "“\(apps[i].name)”"
        let alert = NSAlert()
        alert.messageText = "Remove \(name)?"
        alert.informativeText = "It will be removed from the list. You can add it again later."
        alert.addButton(withTitle: "Remove")
        alert.addButton(withTitle: "Cancel")
        alert.buttons.first?.hasDestructiveAction = true
        alert.beginSheetModal(for: window!) { [weak self] resp in
            guard let self, resp == .alertFirstButtonReturn else { return }
            guard i < self.apps.count else { return }
            self.apps.remove(at: i)
            self.tableView.reloadData()
            self.selectRow(min(i, self.apps.count - 1))
        }
    }

    @objc private func moveRowUp() { move(by: -1) }
    @objc private func moveRowDown() { move(by: 1) }

    private func move(by delta: Int) {
        commit()
        let i = selected
        let j = i + delta
        guard i >= 0, j >= 0, j < apps.count else { return }
        apps.swapAt(i, j)
        tableView.reloadData()
        selectRow(j)
    }

    @objc private func revealConfig() {
        commit()
        ConfigStore.write(Config(apps: apps, sortByFrequency: sortByFrequency))   // ensure the file exists to reveal
        NSWorkspace.shared.activateFileViewerSelecting([ConfigStore.fileURL])
    }

    // MARK: Detect installed supported apps

    /// Supported-catalog apps that are installed but not yet in the list.
    /// Deduped primarily by bundle ID (so "VS Code" matches catalog "Visual Studio Code").
    private func missingSupportedApps() -> [AppEntry] {
        let haveIds = Set(apps.compactMap { $0.bundleId?.lowercased() })
        let haveNames = Set(apps.map { $0.name.lowercased() })
        return SupportedApps.catalog.filter { entry in
            guard AppLocator.url(for: entry) != nil else { return false }   // installed?
            if let bid = entry.bundleId?.lowercased() { return !haveIds.contains(bid) }
            return !haveNames.contains(entry.name.lowercased())
        }
    }

    @objc private func addSupportedApps() {
        commit()
        let missing = missingSupportedApps()
        guard !missing.isEmpty else {
            let alert = NSAlert()
            alert.messageText = "Nothing to add"
            alert.informativeText = "All supported apps that are installed are already in your list."
            alert.beginSheetModal(for: window!)
            return
        }
        offerToAdd(missing)
    }

    /// Checklist sheet: one pre-checked row (icon + name) per detected app.
    private func offerToAdd(_ missing: [AppEntry]) {
        let rowH: CGFloat = 26
        let width: CGFloat = 320
        let container = NSView(frame: NSRect(x: 0, y: 0, width: width,
                                             height: rowH * CGFloat(missing.count)))
        var checks: [(NSButton, AppEntry)] = []
        for (i, entry) in missing.enumerated() {
            let y = container.frame.height - rowH * CGFloat(i + 1)
            if let url = AppLocator.url(for: entry) {
                let iv = NSImageView(frame: NSRect(x: 0, y: y + 3, width: 20, height: 20))
                iv.image = NSWorkspace.shared.icon(forFile: url.path)
                container.addSubview(iv)
            }
            let cb = NSButton(checkboxWithTitle: entry.name, target: nil, action: nil)
            cb.state = .on
            cb.frame = NSRect(x: 28, y: y + 3, width: width - 32, height: 20)
            container.addSubview(cb)
            checks.append((cb, entry))
        }

        let alert = NSAlert()
        alert.messageText = "Add supported apps"
        alert.informativeText = "These installed apps aren't in your list yet. Choose which to add."
        alert.accessoryView = container
        alert.addButton(withTitle: "Add")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window!) { [weak self] resp in
            guard let self, resp == .alertFirstButtonReturn else { return }
            let chosen = checks.filter { $0.0.state == .on }.map { $0.1 }
            guard !chosen.isEmpty else { return }
            let start = self.apps.count
            self.apps.append(contentsOf: chosen)
            self.tableView.reloadData()
            self.selectRow(start)
        }
    }

    @objc private func done() {
        window?.close()
    }
}

extension SettingsWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        commit()
        onClose(Config(apps: apps, sortByFrequency: sortByFrequency))
    }
}

extension SettingsWindowController: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int { apps.count }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?,
                   row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("cell")
        let cell = (tableView.makeView(withIdentifier: id, owner: self) as? AppCellView)
            ?? { let c = AppCellView(); c.identifier = id; return c }()
        let entry = apps[row]
        cell.textField?.stringValue = entry.name.isEmpty ? "Untitled" : entry.name
        cell.textField?.textColor = entry.enabled ? .labelColor : .tertiaryLabelColor
        cell.checkbox.state = entry.enabled ? .on : .off
        cell.checkbox.target = self
        cell.checkbox.action = #selector(toggleEnabled(_:))
        cell.checkbox.toolTip = entry.enabled ? "Enabled — shown in the picker"
                                              : "Disabled — hidden from the picker"
        let icon: NSImage
        if let url = AppLocator.url(for: entry) {
            icon = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            icon = NSWorkspace.shared.icon(for: .applicationBundle)
        }
        cell.imageView?.image = icon
        cell.imageView?.alphaValue = entry.enabled ? 1.0 : 0.4
        cell.pin.state = entry.pinned ? .on : .off
        cell.pin.contentTintColor = entry.pinned ? .controlAccentColor : .tertiaryLabelColor
        cell.pin.target = self
        cell.pin.action = #selector(togglePinned(_:))
        cell.pin.toolTip = entry.pinned ? "Pinned — always first in the picker"
                                        : "Pin to always show first in the picker"
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) { syncForm() }

    @objc private func toggleEnabled(_ sender: NSButton) {
        let row = tableView.row(for: sender)
        guard row >= 0 && row < apps.count else { return }
        apps[row].enabled = (sender.state == .on)
        tableView.reloadData(forRowIndexes: IndexSet(integer: row),
                             columnIndexes: IndexSet(integer: 0))
    }

    @objc private func togglePinned(_ sender: NSButton) {
        let row = tableView.row(for: sender)
        guard row >= 0 && row < apps.count else { return }
        apps[row].pinned = (sender.state == .on)
        tableView.reloadData(forRowIndexes: IndexSet(integer: row),
                             columnIndexes: IndexSet(integer: 0))
    }
}

/// Table row: enable/disable checkbox + app icon + name + pin toggle.
final class AppCellView: NSTableCellView {
    let checkbox = NSButton()
    let pin = NSButton()

    init() {
        super.init(frame: .zero)
        checkbox.setButtonType(.switch)
        checkbox.title = ""
        checkbox.frame = NSRect(x: 6, y: 7, width: 18, height: 18)
        addSubview(checkbox)

        let image = NSImageView(frame: NSRect(x: 28, y: 5, width: 20, height: 20))
        let text = NSTextField(labelWithString: "")
        text.frame = NSRect(x: 54, y: 6, width: 144, height: 18)
        text.font = .systemFont(ofSize: 12)
        text.lineBreakMode = .byTruncatingTail
        imageView = image
        textField = text
        addSubview(image)
        addSubview(text)

        pin.setButtonType(.toggle)
        pin.isBordered = false
        pin.imagePosition = .imageOnly
        pin.image = NSImage(systemSymbolName: "pin", accessibilityDescription: "Pin")
        pin.alternateImage = NSImage(systemSymbolName: "pin.fill", accessibilityDescription: "Pinned")
        pin.frame = NSRect(x: 204, y: 6, width: 20, height: 18)
        addSubview(pin)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }
}

extension SettingsWindowController: NSTextFieldDelegate {
    func controlTextDidChange(_ obj: Notification) { commit() }
}

// MARK: - Entry point

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = AppController()
app.delegate = controller
app.servicesProvider = controller
app.run()
