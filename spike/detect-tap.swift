#!/usr/bin/env swift

// TUK Spike S0-1: 마이크 충격음 감지
//
// 실행: swift spike/detect-tap.swift
// 종료: Ctrl+C
//
// 검증 목표:
//   1. 평소 환경 노이즈 dB는 얼마인가?
//   2. "맥북 툭" 했을 때 dB는 얼마나 튀는가?
//   3. 키보드 타이핑, 말소리, 음악과 구분 가능한가?
//
// 첫 실행 시 macOS 마이크 권한 다이얼로그가 뜹니다. 허용해주세요.

import Foundation
import AVFoundation

let DELTA_DB_TAP: Float = 25.0
let AMBIENT_ALPHA: Float = 0.01
let LOW_PASS_ALPHA: Float = 0.01
let COOLDOWN_SEC: TimeInterval = 0.5
let AMBIENT_REPORT_INTERVAL: TimeInterval = 2.0
let AMBIENT_INIT_DB: Float = -50.0

final class TapDetector {
    private let engine = AVAudioEngine()
    private var lastTap = Date.distantPast
    private var lastAmbientReport = Date()
    private var lowPassState: Float = 0
    private var ambientDB: Float = AMBIENT_INIT_DB

    func start() throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        print("🎤 Input format: \(format)")
        print("🎯 Detection: ambient + \(DELTA_DB_TAP) dB  (dynamic baseline)")
        print("   Listening... (Ctrl+C to stop)\n")

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }
        try engine.start()
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }

        var rawSumSq: Float = 0
        var lowSumSq: Float = 0

        for i in 0..<count {
            let sample = data[i]
            rawSumSq += sample * sample

            lowPassState += LOW_PASS_ALPHA * (sample - lowPassState)
            lowSumSq += lowPassState * lowPassState
        }

        let rawRMS = sqrt(rawSumSq / Float(count))
        let lowRMS = sqrt(lowSumSq / Float(count))

        let rawDB = 20 * log10(max(rawRMS, 1e-9))
        let lowDB = 20 * log10(max(lowRMS, 1e-9))

        let delta = rawDB - ambientDB
        let now = Date()
        let isTap = delta > DELTA_DB_TAP

        if isTap, now.timeIntervalSince(lastTap) > COOLDOWN_SEC {
            lastTap = now
            let stamp = Self.formatter.string(from: now)
            print("👀 [\(stamp)] TAP  Δ=\(fmt(delta)) dB  raw=\(fmt(rawDB))  low=\(fmt(lowDB))  ambient=\(fmt(ambientDB))")
        } else if !isTap {
            ambientDB += AMBIENT_ALPHA * (rawDB - ambientDB)
            if now.timeIntervalSince(lastAmbientReport) > AMBIENT_REPORT_INTERVAL {
                lastAmbientReport = now
                let stamp = Self.formatter.string(from: now)
                print("   [\(stamp)] ambient=\(fmt(ambientDB)) dB  (raw=\(fmt(rawDB))  low=\(fmt(lowDB)))")
            }
        }
    }

    private func fmt(_ v: Float) -> String { String(format: "%6.1f", v) }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()
}

let detector = TapDetector()
do {
    try detector.start()
    RunLoop.main.run()
} catch {
    print("❌ Failed to start audio engine: \(error)")
    exit(1)
}
