import AppKit
import AVFoundation
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var statusMenuItem: NSMenuItem?
    private var prefsWindow: NSWindow?
    private let detector = TapDetector()
    private let injector = TerminalInjector()
    private let angryMode = AngryMode()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        requestNotifications()
        requestMicAndStart()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "hand.tap", accessibilityDescription: "TUK")
            button.imagePosition = .imageLeft
            button.toolTip = "TUK — tap your Mac to nudge your AI agent"
        }

        let menu = NSMenu()
        let status = NSMenuItem(title: "Initializing…", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Preferences…", action: #selector(openPreferences), keyEquivalent: ","))
        menu.addItem(NSMenuItem(title: "About TUK", action: #selector(openAbout), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit TUK", action: #selector(quit), keyEquivalent: "q"))
        item.menu = menu

        statusItem = item
        statusMenuItem = status
    }

    private func requestMicAndStart() {
        AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                if granted {
                    self.startDetector()
                } else {
                    self.updateStatus("Mic permission denied")
                    NSLog("Mic permission denied")
                }
            }
        }
    }

    private func startDetector() {
        detector.onTap = { [weak self] in
            self?.handleTap()
        }
        do {
            try detector.start()
            updateStatus("Listening for taps")
        } catch {
            updateStatus("Detector failed")
            NSLog("Failed to start detector: \(error)")
        }
    }

    private func handleTap() {
        NSLog("👀 TAP detected")
        let stamp = Self.timeFormatter.string(from: Date())
        flashButton()

        let promptOverride: String?
        let level: Int

        switch angryMode.register() {
        case .disabled:
            promptOverride = nil
            level = 0
        case .skip(let count):
            updateStatus("[\(stamp)] Angry build-up ×\(count)")
            NSLog("⏸ Tap silenced — Angry Mode build-up ×\(count)")
            return
        case .send(let prompt, let lvl):
            promptOverride = prompt
            level = lvl
        }

        playSound()

        let levelSuffix = level > 0 ? "  (angry ×\(level))" : ""
        let notifTitle = level >= 5
            ? "😡 Agent nudged…"
            : level >= 3 ? "😠 Agent nudged…" : "👀 Agent nudged…"

        let outcome = injector.inject(promptOverride: promptOverride)
        switch outcome {
        case .injected(let target):
            updateStatus("[\(stamp)] Nudged \(target)\(levelSuffix)")
            notify(title: notifTitle, body: target)
            NSLog("✅ Injected into \(target)\(levelSuffix)")
        case .unsupported(_, let name):
            updateStatus("[\(stamp)] Unsupported: \(name)")
            notify(title: "TUK", body: "Unsupported app: \(name)")
            NSLog("⚠️ Unsupported app: \(name)")
        case .failed(let reason):
            updateStatus("[\(stamp)] Failed: \(reason)")
            notify(title: "TUK — failed", body: reason)
            NSLog("❌ Inject failed: \(reason)")
        }
    }

    private func flashButton() {
        guard let button = statusItem?.button else { return }
        button.title = "툭!"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak button] in
            button?.title = ""
        }
    }

    private func updateStatus(_ text: String) {
        statusMenuItem?.title = text
    }

    @objc private func openAbout() {
        NSApp.activate(ignoringOtherApps: true)
        let credits = NSAttributedString(
            string: "Tap your Mac to nudge your AI agent.\n\nA physical interface for AI coding agents.",
            attributes: [.font: NSFont.systemFont(ofSize: 11)]
        )
        let options: [NSApplication.AboutPanelOptionKey: Any] = [
            .applicationName: "TUK",
            .applicationVersion: "0.1.0",
            .credits: credits
        ]
        NSApp.orderFrontStandardAboutPanel(options: options)
    }

    @objc private func openPreferences() {
        NSApp.activate(ignoringOtherApps: true)
        if let win = prefsWindow {
            win.makeKeyAndOrderFront(nil)
            return
        }
        let hosting = NSHostingController(rootView: PreferencesView())
        let win = NSWindow(contentViewController: hosting)
        win.title = "TUK Preferences"
        win.styleMask = [.titled, .closable]
        win.isReleasedWhenClosed = false
        win.setContentSize(NSSize(width: 500, height: 720))
        win.center()
        win.makeKeyAndOrderFront(nil)
        prefsWindow = win
    }

    @objc private func setCmuxPassword() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "cmux Socket Password"
        alert.informativeText = "Enter the socket password from cmux Settings. TUK will pass it as --password so it can send messages to cmux even when launched outside cmux."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")

        let textField = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 280, height: 24))
        textField.placeholderString = "Password"
        if let saved = UserDefaults.standard.string(forKey: "cmuxSocketPassword") {
            textField.stringValue = saved
        }
        alert.accessoryView = textField

        if alert.runModal() == .alertFirstButtonReturn {
            let pw = textField.stringValue
            UserDefaults.standard.set(pw, forKey: "cmuxSocketPassword")
            NSLog("cmux password saved (length=\(pw.count))")
        }
    }

    private func requestNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            NSLog("Notification permission granted=\(granted), error=\(String(describing: error))")
        }
    }

    private func playSound() {
        guard UserDefaults.standard.bool(forKey: "soundEnabled") else { return }
        NSSound(named: NSSound.Name("Tink"))?.play()
    }

    private func notify(title: String, body: String) {
        guard UserDefaults.standard.bool(forKey: "notificationsEnabled") else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("Notification error: \(error)") }
        }
    }

    @objc private func quit() {
        detector.stop()
        NSApp.terminate(nil)
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}
