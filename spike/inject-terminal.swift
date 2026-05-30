#!/usr/bin/env swift

// TUK Spike S0-2: 활성 터미널에 메시지 자동 입력
//
// 실행: swift spike/inject-terminal.swift
//
// 사전 준비:
//   1. Terminal.app 또는 iTerm2 창을 띄우고 그 안에서 claude / codex 등을 실행해두세요.
//   2. 이 스크립트를 실행하기 전에 해당 터미널 창을 클릭해서 포커스 상태로 만들어주세요.
//   3. (스크립트 실행 후 2초 카운트다운이 있어서 포커스를 옮길 시간이 있습니다)
//
// 검증 목표:
//   1. 포커스된 앱(Terminal/iTerm2) 식별이 되는가?
//   2. 메시지가 해당 세션에 입력 + 엔터까지 되는가?
//   3. AppleScript 자동화 권한 다이얼로그가 어떻게 뜨는가?

import Foundation
import AppKit

let DEFAULT_PROMPT = "What's your current status? If blocked, explain the blocker. If working, summarize current progress in one sentence."

let COUNTDOWN: Int = 2

func runAppleScript(_ source: String) -> (output: String?, error: String?) {
    var errorDict: NSDictionary?
    guard let script = NSAppleScript(source: source) else {
        return (nil, "Failed to construct NSAppleScript")
    }
    let result = script.executeAndReturnError(&errorDict)
    if let err = errorDict {
        return (nil, "\(err)")
    }
    return (result.stringValue, nil)
}

func escapeForAppleScript(_ s: String) -> String {
    return s
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
}

func runCmux(_ args: [String]) -> (exitCode: Int32, stdout: String, stderr: String) {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    task.arguments = ["cmux"] + args
    let outPipe = Pipe()
    let errPipe = Pipe()
    task.standardOutput = outPipe
    task.standardError = errPipe
    do {
        try task.run()
        task.waitUntilExit()
    } catch {
        return (1, "", "\(error)")
    }
    let out = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    let err = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    return (task.terminationStatus, out, err)
}

func injectViaCmux(text: String, dryRun: Bool) -> Never {
    print("\n🧩 cmux detected — using native CLI.")
    let id = runCmux(["identify", "--json"])
    if id.exitCode != 0 {
        print("❌ cmux identify failed (\(id.exitCode)): \(id.stderr)")
        exit(1)
    }
    guard let data = id.stdout.data(using: .utf8),
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let focused = json["focused"] as? [String: Any],
          let surfaceRef = focused["surface_ref"] as? String,
          let surfaceType = focused["surface_type"] as? String else {
        print("❌ Failed to parse cmux identify output:\n\(id.stdout)")
        exit(1)
    }
    print("   focused: \(surfaceRef) (\(surfaceType))")

    guard surfaceType == "terminal" else {
        print("⚠️  Focused surface is not terminal (\(surfaceType)). Aborting to avoid injecting into a non-terminal pane.")
        exit(0)
    }

    if dryRun {
        print("\n🧪 Dry-run: would run `cmux send --surface \(surfaceRef) \"<prompt>\\n\"`")
        exit(0)
    }

    let send = runCmux(["send", "--surface", surfaceRef, text + "\\n"])
    if send.exitCode != 0 {
        print("❌ cmux send failed (\(send.exitCode)): \(send.stderr)")
        exit(1)
    }
    print("✅ Injected into \(surfaceRef) via cmux send.")
    exit(0)
}

let args = Array(CommandLine.arguments.dropFirst())
let dryRun = args.contains("--dry-run")
let promptArgs = args.filter { $0 != "--dry-run" }
let prompt = promptArgs.isEmpty ? DEFAULT_PROMPT : promptArgs.joined(separator: " ")

let escaped = escapeForAppleScript(prompt)

if dryRun {
    print("🧪 DRY RUN  (no input will be injected)\n")
}
print("📝 Prompt: \(prompt)\n")

for n in stride(from: COUNTDOWN, through: 1, by: -1) {
    print("⏳ Switch focus to your target terminal... \(n)")
    Thread.sleep(forTimeInterval: 1.0)
}

let frontApp = NSWorkspace.shared.frontmostApplication
let name = frontApp?.localizedName ?? "?"
let bundleID = frontApp?.bundleIdentifier ?? "unknown"
print("\n🎯 Frontmost app: \(name)  (\(bundleID))")

if name.lowercased() == "cmux" || bundleID.lowercased().contains("cmux") {
    injectViaCmux(text: prompt, dryRun: dryRun)
}

let script: String

switch bundleID {
case "com.apple.Terminal":
    script = """
    tell application "Terminal"
      activate
      do script "\(escaped)" in front window
    end tell
    """
case "com.googlecode.iterm2":
    script = """
    tell application "iTerm2"
      tell current session of current window
        write text "\(escaped)" newline NO
      end tell
    end tell
    delay 0.05
    tell application "System Events"
      key code 36
    end tell
    """
default:
    print("⚠️  Unsupported terminal. Falling back to System Events keystroke.")
    print("   (Requires Accessibility permission)")
    script = """
    tell application "System Events"
      keystroke "\(escaped)"
      key code 36
    end tell
    """
}

if dryRun {
    print("\n🧪 Dry-run finished. Would have run script:")
    print("---")
    print(script)
    print("---")
    exit(0)
}

print("\n📜 Running AppleScript...")
let (out, err) = runAppleScript(script)

if let err = err {
    print("❌ Error: \(err)")
    exit(1)
}

print("✅ Injected.")
if let out = out, !out.isEmpty {
    print("   Output: \(out)")
}
