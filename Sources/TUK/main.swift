import AppKit
import Foundation

// One-shot migration: rescue any custom Tap-1 message that was saved to the
// removed angryLevelsJSON store back into the simple nudgePrompt key.
if (UserDefaults.standard.string(forKey: "nudgePrompt") ?? "").isEmpty,
   let data = UserDefaults.standard.data(forKey: "angryLevelsJSON"),
   let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
   let tap1 = arr.first(where: { ($0["threshold"] as? Int) == 1 }),
   let msg = tap1["message"] as? String, !msg.isEmpty {
    UserDefaults.standard.set(msg, forKey: "nudgePrompt")
}
UserDefaults.standard.removeObject(forKey: "angryLevelsJSON")
UserDefaults.standard.removeObject(forKey: "angryModeEnabled")
UserDefaults.standard.removeObject(forKey: "angryResetIntervalSec")

UserDefaults.standard.register(defaults: [
    "deltaThresholdDB": 25.0,
    "cooldownSec": 0.5,
    "notificationsEnabled": true,
    "soundEnabled": true,
    "nudgePrompt": "What's your current status? If blocked, explain the blocker. If working, summarize current progress in one sentence."
])

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
