import AppKit
import Foundation

final class DropView: NSView {
    var onFile: ((URL) -> Void)?
    var onError: ((String) -> Void)?
    private let title = NSTextField(labelWithString: "Drop a ROM file here")
    private let detail = NSTextField(labelWithString: "or use Choose BIN")

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.borderWidth = 1
        layer?.cornerRadius = 12
        registerForDraggedTypes([.fileURL])
        title.font = .systemFont(ofSize: 21, weight: .semibold)
        detail.textColor = .secondaryLabelColor
        let stack = NSStackView(views: [title, detail])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                               options: [.urlReadingFileURLsOnly: true]),
              urls.count == 1 else { return [] }
        return .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                               options: [.urlReadingFileURLsOnly: true]) as? [URL],
              urls.count == 1 else {
            onError?("Drop one file at a time.")
            return false
        }
        onFile?(urls[0])
        return true
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private let result = NSTextField(wrappingLabelWithString: "Select a file to see its ROM information.")
    private let status = NSTextField(wrappingLabelWithString: "Offline and read-only. Checksum is not checked.")

    func applicationDidFinishLaunching(_ notification: Notification) {
        let content = NSView()
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 650, height: 480),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "RX-8 ROM Checker"
        window.minSize = NSSize(width: 520, height: 430)
        window.contentView = content
        let heading = NSTextField(labelWithString: "RX-8 ROM Checker")
        heading.font = .systemFont(ofSize: 24, weight: .bold)
        let drop = DropView(frame: .zero)
        drop.translatesAutoresizingMaskIntoConstraints = false
        drop.heightAnchor.constraint(equalToConstant: 130).isActive = true
        drop.onFile = { [weak self] in self?.showFile($0) }
        drop.onError = { [weak self] in self?.showError($0) }
        let button = NSButton(title: "Choose BIN…", target: self, action: #selector(chooseFile))
        button.bezelStyle = .rounded
        result.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        result.lineBreakMode = .byWordWrapping
        result.isSelectable = true
        status.textColor = .secondaryLabelColor
        status.font = .systemFont(ofSize: 12)
        let stack = NSStackView(views: [heading, drop, button, result, status])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -18),
            drop.widthAnchor.constraint(equalTo: stack.widthAnchor),
            result.widthAnchor.constraint(equalTo: stack.widthAnchor),
            status.widthAnchor.constraint(equalTo: stack.widthAnchor)
        ])
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedFileTypes = ["bin"]
        if panel.runModal() == .OK, let url = panel.url { showFile(url) }
    }

    private func showError(_ message: String) {
        result.stringValue = "Unable to inspect file:\n\(message)"
        status.stringValue = "Offline and read-only. Checksum is not checked."
    }

    private func showFile(_ url: URL) {
        do {
            let rom = try RomInspection.inspect(file: url)
            let sizeStatus = rom.expectedSize ? "512 KiB (expected size)" : "unexpected size; expected 512 KiB"
            let cal = rom.calibrationIDs.isEmpty ? "Not found" : rom.calibrationIDs.joined(separator: ", ")
            result.stringValue = """
            File:             \(rom.fileName)
            Size:             \(rom.sizeBytes) bytes — \(sizeStatus)
            Strategy ID:      \(rom.strategyID ?? "Not found")
            Calibration ID:   \(cal)
            SHA-256:          \(rom.sha256)
            """
            var warnings = ["Offline and read-only. Checksum is not checked."]
            if !rom.expectedSize { warnings.append("IDs on an unexpected-size file may be unrelated.") }
            if rom.calibrationIDs.count > 1 { warnings.append("Multiple calibration IDs found; verify manually.") }
            if rom.invalidCalibrationMarkers > 0 { warnings.append("Malformed or incomplete calibration marker found.") }
            warnings.append("Identification does not confirm ECU compatibility or flash safety.")
            status.stringValue = warnings.joined(separator: "\n")
        } catch {
            showError(error.localizedDescription)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct Main {
    static func main() {
        if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--inspect-json" {
            do {
                let rom = try RomInspection.inspect(file: URL(fileURLWithPath: CommandLine.arguments[2]))
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.sortedKeys]
                FileHandle.standardOutput.write(try encoder.encode(rom))
                FileHandle.standardOutput.write(Data("\n".utf8))
            } catch {
                fputs("Error: \(error.localizedDescription)\n", stderr)
                exit(1)
            }
            return
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }
}
