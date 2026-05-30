import AppKit
import Foundation

final class TerminalInjector {
    private var defaultPrompt: String {
        let stored = UserDefaults.standard.string(forKey: "nudgePrompt") ?? ""
        return stored.isEmpty
            ? "What's your current status? If blocked, explain the blocker. If working, summarize current progress in one sentence."
            : stored
    }

    enum Outcome {
        case injected(target: String)
        case unsupported(bundleID: String, appName: String)
        case failed(reason: String)
    }

    func inject(promptOverride: String? = nil) -> Outcome {
        let prompt = promptOverride ?? defaultPrompt

        guard let app = NSWorkspace.shared.frontmostApplication else {
            return .failed(reason: "No frontmost app")
        }
        let bundleID = app.bundleIdentifier ?? "unknown"
        let name = app.localizedName ?? "?"

        if name.lowercased() == "cmux" || bundleID.lowercased().contains("cmux") {
            return injectViaCmux(prompt: prompt)
        }

        switch bundleID {
        case "com.apple.Terminal":
            return injectViaTerminalApp(prompt: prompt)
        case "com.googlecode.iterm2":
            return injectViaITerm2(prompt: prompt)
        default:
            return .unsupported(bundleID: bundleID, appName: name)
        }
    }

    // MARK: - cmux

    private func injectViaCmux(prompt: String) -> Outcome {
        let client = CmuxSocketClient()
        let password = UserDefaults.standard.string(forKey: "cmuxSocketPassword") ?? ""

        var identifyPayload: [String: Any] = [
            "id": "tuk-identify",
            "method": "system.identify",
            "params": [:]
        ]
        if !password.isEmpty { identifyPayload["password"] = password }

        let identifyResult = client.request(identifyPayload)
        let surfaceRef: String
        switch identifyResult {
        case .failure(let err):
            return .failed(reason: "cmux identify: \(err)")
        case .success(let response):
            guard let result = response["result"] as? [String: Any],
                  let focused = result["focused"] as? [String: Any],
                  let ref = focused["surface_ref"] as? String,
                  let type = focused["surface_type"] as? String else {
                return .failed(reason: "cmux identify: unexpected response shape")
            }
            guard type == "terminal" else {
                return .failed(reason: "Focused surface is \(type), not terminal")
            }
            surfaceRef = ref
        }

        var sendPayload: [String: Any] = [
            "id": "tuk-send",
            "method": "surface.send_text",
            "params": [
                "text": prompt + "\n",
                "surface": surfaceRef
            ]
        ]
        if !password.isEmpty { sendPayload["password"] = password }

        switch client.request(sendPayload) {
        case .failure(let err):
            return .failed(reason: "cmux send: \(err)")
        case .success:
            return .injected(target: "cmux \(surfaceRef)")
        }
    }

    // MARK: - Terminal.app

    private func injectViaTerminalApp(prompt: String) -> Outcome {
        let script = """
        tell application "Terminal"
          activate
          do script "\(escapeForAppleScript(prompt))" in front window
        end tell
        """
        if let err = runAppleScript(script) {
            return .failed(reason: "Terminal.app AppleScript: \(err)")
        }
        return .injected(target: "Terminal.app")
    }

    // MARK: - iTerm2

    private func injectViaITerm2(prompt: String) -> Outcome {
        let script = """
        tell application "iTerm2"
          tell current session of current window
            write text "\(escapeForAppleScript(prompt))" newline NO
          end tell
        end tell
        delay 0.05
        tell application "System Events"
          key code 36
        end tell
        """
        if let err = runAppleScript(script) {
            return .failed(reason: "iTerm2 AppleScript: \(err)")
        }
        return .injected(target: "iTerm2")
    }

    // MARK: - AppleScript helpers

    private func runAppleScript(_ source: String) -> String? {
        var errorDict: NSDictionary?
        guard let script = NSAppleScript(source: source) else {
            return "Failed to construct NSAppleScript"
        }
        _ = script.executeAndReturnError(&errorDict)
        if let err = errorDict {
            return "\(err)"
        }
        return nil
    }

    private func escapeForAppleScript(_ s: String) -> String {
        return s
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }
}
