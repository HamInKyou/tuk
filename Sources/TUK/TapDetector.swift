import AVFoundation
import Foundation

final class TapDetector {
    var onTap: (() -> Void)?

    private let ambientAlpha: Float = 0.01
    private let lowPassAlpha: Float = 0.01
    private let initialAmbientDB: Float = -50.0

    private var deltaThresholdDB: Float {
        Float(UserDefaults.standard.double(forKey: "deltaThresholdDB"))
    }

    private var cooldown: TimeInterval {
        UserDefaults.standard.double(forKey: "cooldownSec")
    }

    private let engine = AVAudioEngine()
    private var lastTap = Date.distantPast
    private var lowPassState: Float = 0
    private var ambientDB: Float = -50.0
    private(set) var isRunning = false

    func start() throws {
        guard !isRunning else { return }
        ambientDB = initialAmbientDB
        lowPassState = 0

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }
        try engine.start()
        isRunning = true
        NSLog("TapDetector started — format=\(format)")
    }

    func stop() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }

        var rawSumSq: Float = 0
        for i in 0..<count {
            let sample = data[i]
            rawSumSq += sample * sample
            lowPassState += lowPassAlpha * (sample - lowPassState)
        }

        let rawRMS = sqrt(rawSumSq / Float(count))
        let rawDB = 20 * log10(max(rawRMS, 1e-9))

        let delta = rawDB - ambientDB
        let now = Date()
        let isTap = delta > deltaThresholdDB

        if isTap, now.timeIntervalSince(lastTap) > cooldown {
            lastTap = now
            DispatchQueue.main.async { [weak self] in
                self?.onTap?()
            }
        } else if !isTap {
            ambientDB += ambientAlpha * (rawDB - ambientDB)
        }
    }
}
