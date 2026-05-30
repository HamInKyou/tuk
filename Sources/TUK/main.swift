import AppKit

UserDefaults.standard.register(defaults: [
    "deltaThresholdDB": 25.0,
    "cooldownSec": 0.5,
    "notificationsEnabled": true,
    "soundEnabled": true,
    "nudgePrompt": "What's your current status? If blocked, explain the blocker. If working, summarize current progress in one sentence.",
    "angryModeEnabled": false,
    "angryResetIntervalSec": 30.0
])

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
