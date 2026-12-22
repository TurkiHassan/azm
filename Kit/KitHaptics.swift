import CoreHaptics
import UIKit

/// Choreographed physical haptics built on `CoreHaptics` (`CHHapticEngine`).
/// Every app material (minted metal, split-flap mechanics, machined aluminum,
/// archival paper, water, oud harmonics) speaks through distinct transient +
/// continuous tactile envelopes, with automatic pre-warmed UIKit fallback.
enum HapticSignature {
    /// Cascading minted coins with ascending metallic crispness (Madar).
    case coinCascade(count: Int)
    /// Rapid mechanical split-flap clatter burst (Sirb).
    case splitFlapClatter(steps: Int)
    /// Machined aluminum rotary detent click (Sakan, Maida timer, Hilal).
    case magneticDetent(heavy: Bool)
    /// Continuous fibrous tear friction modulated by tear progress (Mawsim).
    case paperTear(progress: Double)
    /// Decisive tear separation snap + thud (Mawsim).
    case paperSnap
    /// Soft rising liquid pour texture pulse (Nabta).
    case liquidPour(intensity: Double)
    /// Warm resonant swell when pitch or Qibla locks into alignment (Lahn, Hilal).
    case harmonicLock
    /// Deep `dum` thump vs crisp `tak` snap for Arabic iqa' cycles (Lahn).
    case rhythmBeat(dum: Bool)
    /// Soft elastic boundary bump when reaching a dial or scroll limit.
    case rubberBoundary
    /// Celebratory ascending chord of tactile taps (completions, milestones).
    case celebration
    /// A plate sliding home on a bar: a thud that grows with its kilograms (Azm).
    case plateLoad(kg: Double)
    /// One notch of a turning load; `load` is 0 (empty bar) to 1 (very heavy) (Azm).
    case loadDetent(load: Double)
}

final class KitHaptics {
    static let shared = KitHaptics()

    private var engine: CHHapticEngine?
    private let supportsCoreHaptics: Bool

    // Pre-warmed UIKit generators (zero first-touch latency, even when CoreHaptics is unavailable).
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let selectionGen = UISelectionFeedbackGenerator()
    private let notificationGen = UINotificationFeedbackGenerator()

    private init() {
        supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        prepareEngine()
        prewarmUIKit()
    }

    func prewarmUIKit() {
        lightImpact.prepare()
        rigidImpact.prepare()
        softImpact.prepare()
        selectionGen.prepare()
    }

    private func prepareEngine() {
        guard supportsCoreHaptics else { return }
        do {
            let eng = try CHHapticEngine()
            eng.playsHapticsOnly = true
            eng.isAutoShutdownEnabled = true
            eng.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            eng.stoppedHandler = { _ in }
            try eng.start()
            engine = eng
        } catch {
            engine = nil
        }
    }

    // MARK: - Fast UIKit cue path (replaces un-prepared per-tap instantiation)

    func triggerUIKit(for cue: Cue) {
        guard KitSound.shared.hapticsEnabled else { return }
        switch cue {
        case .tap, .close, .scroll:
            lightImpact.impactOccurred(intensity: 0.55)
            lightImpact.prepare()
        case .tick:
            rigidImpact.impactOccurred(intensity: 0.42)
            rigidImpact.prepare()
        case .select, .toggle, .pluck:
            selectionGen.selectionChanged()
            selectionGen.prepare()
        case .drop, .bong, .fall:
            heavyImpact.impactOccurred(intensity: 0.82)
            heavyImpact.prepare()
        case .confirm:
            notificationGen.notificationOccurred(.success)
            notificationGen.prepare()
        case .error:
            notificationGen.notificationOccurred(.error)
            notificationGen.prepare()
        case .open, .rise, .glass, .scratch:
            softImpact.impactOccurred(intensity: 0.7)
            softImpact.prepare()
        }
    }

    // MARK: - Choreographed CoreHaptics Signatures

    func play(_ signature: HapticSignature) {
        guard KitSound.shared.hapticsEnabled else { return }
        guard supportsCoreHaptics else {
            fallbackUIKit(signature)
            return
        }

        if engine == nil { prepareEngine() }
        guard let engine else {
            fallbackUIKit(signature)
            return
        }

        let events = buildEvents(for: signature)
        guard !events.isEmpty else { return }

        do {
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            fallbackUIKit(signature)
        }
    }

    private func buildEvents(for signature: HapticSignature) -> [CHHapticEvent] {
        switch signature {
        case .coinCascade(let count):
            let n = max(1, min(count, 8))
            return (0..<n).map { i in
                let f = Float(i) / Float(max(1, n - 1))
                return CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45 + 0.45 * f),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.65 + 0.30 * f)
                    ],
                    relativeTime: Double(i) * 0.055
                )
            }

        case .splitFlapClatter(let steps):
            let n = max(1, min(steps, 10))
            return (0..<n).map { i in
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.38 + Float(i % 2) * 0.14),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.88)
                    ],
                    relativeTime: Double(i) * 0.038
                )
            }

        case .magneticDetent(let heavy):
            return [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: heavy ? 0.78 : 0.46),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: heavy ? 0.72 : 0.85)
                    ],
                    relativeTime: 0
                )
            ]

        case .plateLoad(let kg):
            let w = Float(max(0, min(1, kg / 25)))
            return [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5 + 0.5 * w),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7 - 0.4 * w)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticContinuous, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.18 + 0.27 * w),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
                ], relativeTime: 0.015, duration: 0.05 + 0.09 * Double(w))
            ]

        case .loadDetent(let load):
            let l = Float(max(0, min(1, load)))
            return [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.28 + 0.62 * l),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.85 - 0.5 * l)
                ], relativeTime: 0)
            ]

        case .paperTear(let progress):
            let p = Float(max(0, min(1, progress)))
            return [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.25 + p * 0.45),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.75 + p * 0.2)
                    ],
                    relativeTime: 0,
                    duration: 0.045
                )
            ]

        case .paperSnap:
            return [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.95),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                    ],
                    relativeTime: 0
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.65),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.22)
                    ],
                    relativeTime: 0.14
                )
            ]

        case .liquidPour(let intensity):
            let v = Float(max(0.15, min(1, intensity)))
            return [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.22 + v * 0.35),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18 + v * 0.25)
                    ],
                    relativeTime: 0,
                    duration: 0.09
                )
            ]

        case .harmonicLock:
            return [
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.42),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.28)
                    ],
                    relativeTime: 0,
                    duration: 0.16
                ),
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.9),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
                    ],
                    relativeTime: 0.06
                )
            ]

        case .rhythmBeat(let dum):
            return [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: dum ? 0.92 : 0.55),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: dum ? 0.2 : 0.92)
                    ],
                    relativeTime: 0
                )
            ]

        case .rubberBoundary:
            return [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.35),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
                    ],
                    relativeTime: 0
                )
            ]

        case .celebration:
            return [
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
                ], relativeTime: 0),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.72),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.78)
                ], relativeTime: 0.08),
                CHHapticEvent(eventType: .hapticTransient, parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.96),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
                ], relativeTime: 0.17)
            ]
        }
    }

    private func fallbackUIKit(_ signature: HapticSignature) {
        switch signature {
        case .coinCascade, .splitFlapClatter, .magneticDetent(heavy: false):
            rigidImpact.impactOccurred(intensity: 0.5)
        case .magneticDetent(heavy: true), .rhythmBeat(dum: true):
            heavyImpact.impactOccurred(intensity: 0.85)
        case .rhythmBeat(dum: false):
            rigidImpact.impactOccurred(intensity: 0.5)
        case .paperTear, .liquidPour:
            softImpact.impactOccurred(intensity: 0.4)
        case .paperSnap, .harmonicLock, .celebration:
            notificationGen.notificationOccurred(.success)
        case .rubberBoundary:
            lightImpact.impactOccurred(intensity: 0.4)
        case .plateLoad(let kg):
            heavyImpact.impactOccurred(intensity: 0.5 + 0.5 * min(1, kg / 25))
        case .loadDetent(let load):
            rigidImpact.impactOccurred(intensity: 0.3 + 0.6 * max(0, min(1, load)))
        }
    }
}
