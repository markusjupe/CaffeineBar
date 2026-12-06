import Cocoa

// Menu bar app that runs `caffeinate -di` (prevent display + idle sleep),
// optionally for a fixed duration.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "Not preventing sleep", action: nil, keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "Stop", action: #selector(stop), keyEquivalent: ".")

    private var process: Process?
    private var endDate: Date?
    private var ticker: Timer?

    private let presets: [(title: String, seconds: TimeInterval?)] = [
        ("Indefinitely", nil),
        ("15 minutes", 15 * 60),
        ("30 minutes", 30 * 60),
        ("1 hour", 60 * 60),
        ("2 hours", 2 * 60 * 60),
        ("4 hours", 4 * 60 * 60),
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        buildMenu()
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        stopProcess()
    }

    private func buildMenu() {
        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())

        for preset in presets {
            let item = NSMenuItem(title: preset.title, action: #selector(startPreset(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset.seconds as NSNumber?
            menu.addItem(item)
        }
        let custom = NSMenuItem(title: "Custom duration…", action: #selector(customDuration), keyEquivalent: "")
        custom.target = self
        menu.addItem(custom)

        menu.addItem(.separator())
        stopItem.target = self
        menu.addItem(stopItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    @objc private func startPreset(_ sender: NSMenuItem) {
        let seconds = (sender.representedObject as? NSNumber)?.doubleValue
        start(duration: seconds)
    }

    @objc private func customDuration() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Keep awake for how many minutes?"
        alert.informativeText = "Enter a number of minutes (e.g. 90)."
        alert.addButton(withTitle: "Start")
        alert.addButton(withTitle: "Cancel")

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24))
        field.placeholderString = "Minutes"
        alert.accessoryView = field

        guard alert.runModal() == .alertFirstButtonReturn else { return }
        guard let minutes = Double(field.stringValue.trimmingCharacters(in: .whitespaces)), minutes > 0 else {
            let err = NSAlert()
            err.messageText = "Please enter a positive number of minutes."
            err.runModal()
            return
        }
        start(duration: minutes * 60)
    }

    @objc private func stop() {
        stopProcess()
        refresh()
    }

    private func start(duration: TimeInterval?) {
        stopProcess()

        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        // -w: caffeinate exits if this app dies, so it never outlives us.
        var args = ["-di", "-w", String(getpid())]
        if let duration {
            args += ["-t", String(Int(duration.rounded()))]
            endDate = Date().addingTimeInterval(duration)
        } else {
            endDate = nil
        }
        p.arguments = args
        p.terminationHandler = { [weak self] finished in
            DispatchQueue.main.async {
                guard let self, self.process === finished else { return }
                self.process = nil
                self.endDate = nil
                self.refresh()
            }
        }

        do {
            try p.run()
            process = p
        } catch {
            NSLog("CaffeineBar: failed to start caffeinate: \(error)")
            endDate = nil
        }

        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        refresh()
    }

    private func stopProcess() {
        ticker?.invalidate()
        ticker = nil
        let old = process
        process = nil
        endDate = nil
        old?.terminationHandler = nil
        if old?.isRunning == true { old?.terminate() }
    }

    private func refresh() {
        let active = process?.isRunning == true
        let button = statusItem.button

        button?.image = NSImage(systemSymbolName: active ? "cup.and.saucer.fill" : "cup.and.saucer",
                                accessibilityDescription: "Caffeine")
        if active, let end = endDate {
            let remaining = max(0, end.timeIntervalSinceNow)
            button?.title = " " + format(remaining)
            statusLine.title = "Awake – \(format(remaining)) left"
        } else if active {
            button?.title = " ∞"
            statusLine.title = "Awake – indefinitely"
        } else {
            button?.title = ""
            statusLine.title = "Not preventing sleep"
        }
        stopItem.isEnabled = active
    }

    private func format(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)   // no Dock icon, menu bar only
app.run()
