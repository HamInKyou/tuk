import Foundation

final class AngryMode {
    enum Decision {
        case disabled
        case skip(count: Int)
        case send(prompt: String, level: Int)
    }

    private(set) var count: Int = 0
    private var lastTap: Date = .distantPast

    var resetIntervalSec: TimeInterval {
        UserDefaults.standard.double(forKey: "angryResetIntervalSec")
    }

    var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: "angryModeEnabled")
    }

    private let levels: [(threshold: Int, message: String)] = [
        (3, "Please explain current progress."),
        (5, "You have been silent for a while. Summarize everything you've done.")
    ]

    func register() -> Decision {
        guard isEnabled else { return .disabled }

        let now = Date()
        if now.timeIntervalSince(lastTap) > resetIntervalSec {
            count = 1
        } else {
            count += 1
        }
        lastTap = now

        if let level = levels.first(where: { $0.threshold == count }) {
            return .send(prompt: level.message, level: count)
        }
        return .skip(count: count)
    }
}
