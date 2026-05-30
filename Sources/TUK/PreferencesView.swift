import SwiftUI

struct PreferencesView: View {
    @AppStorage("deltaThresholdDB") private var deltaDB: Double = 25.0
    @AppStorage("cooldownSec") private var cooldown: Double = 0.5
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @AppStorage("soundEnabled") private var soundEnabled = true
    @AppStorage("nudgePrompt") private var prompt = ""
    @AppStorage("angryModeEnabled") private var angryModeEnabled = false
    @AppStorage("angryResetIntervalSec") private var angryResetSec: Double = 30.0
    @State private var launchAtLogin = LaunchAtLogin.isEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GroupBox("Detection") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Sensitivity").frame(width: 90, alignment: .leading)
                        Slider(value: $deltaDB, in: 15...40, step: 1)
                        Text("\(Int(deltaDB)) dB")
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 60, alignment: .trailing)
                    }
                    Text("Tap detected when sound exceeds ambient + Δ dB. Lower = more sensitive.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()

                    HStack {
                        Text("Cooldown").frame(width: 90, alignment: .leading)
                        Slider(value: $cooldown, in: 0.2...3.0, step: 0.1)
                        Text(String(format: "%.1f s", cooldown))
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 60, alignment: .trailing)
                    }
                    Text("Minimum time between two taps. Prevents accidental double-fires.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
            }

            GroupBox("Feedback") {
                VStack(alignment: .leading) {
                    Toggle("Show notification banner", isOn: $notificationsEnabled)
                    Toggle("Play sound", isOn: $soundEnabled)
                }
                .padding(8)
            }

            GroupBox("Angry Mode") {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Escalate message on repeated taps", isOn: $angryModeEnabled)
                    HStack {
                        Text("Reset after").frame(width: 90, alignment: .leading)
                        Slider(value: $angryResetSec, in: 5...120, step: 5)
                        Text("\(Int(angryResetSec)) s")
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 60, alignment: .trailing)
                    }
                    .disabled(!angryModeEnabled)
                    Text("Silent for taps 1–2, escalate at the 3rd tap, peak at the 5th.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
            }

            GroupBox("Startup") {
                Toggle("Launch TUK at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        LaunchAtLogin.set(newValue)
                    }
                    .padding(8)
            }

            GroupBox("Nudge message") {
                TextEditor(text: $prompt)
                    .font(.system(.body, design: .monospaced))
                    .frame(minHeight: 100)
                    .padding(4)
            }

            Spacer()
        }
        .padding()
        .frame(width: 500, height: 720)
    }
}
