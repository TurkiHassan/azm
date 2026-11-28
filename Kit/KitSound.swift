import AVFoundation
import UIKit

/// Semantic interface cues. Each app maps them to files from the shared
/// CC0 library (Kenney "Interface Sounds" + "UI Audio", see Sounds/KENNEY-LICENSE.txt),
/// so the same `.confirm` sounds like a coin in Madar and a flap in Sirb.
enum Cue: String, CaseIterable {
    case tap, select, toggle, open, close, confirm, error, tick, drop, glass, pluck, scroll, bong, scratch, rise, fall
}

/// Which files play for each cue, and how loud. Variants rotate so a repeated
/// action never sounds like a loop.
struct SoundPalette {
    var files: [Cue: [String]]
    var gain: [Cue: Float] = [:]

    static let standard = SoundPalette(files: [
        .tap: ["k_click_002"], .select: ["k_select_002"], .toggle: ["k_toggle_002"],
        .open: ["k_open_002"], .close: ["k_close_002"], .confirm: ["k_confirmation_002"],
        .error: ["k_error_004"], .tick: ["k_tick_002"], .drop: ["k_drop_002"],
        .glass: ["k_glass_002"], .pluck: ["k_pluck_001"], .scroll: ["k_scroll_002"],
        .bong: ["k_bong_001"], .scratch: ["k_scratch_002"], .rise: ["k_maximize_003"], .fall: ["k_minimize_003"],
    ])
}

final class KitSound {
    static let shared = KitSound()
    var palette = SoundPalette.standard
    var masterGain: Float = 0.55

    private var cache: [String: [AVAudioPlayer]] = [:]
    private var rotation: [Cue: Int] = [:]
    private var lastTick: TimeInterval = 0

    static let enabledKey = "kit.sound"
    static let hapticsKey = "kit.haptics"
    var enabled: Bool { UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true }
    var hapticsEnabled: Bool { UserDefaults.standard.object(forKey: Self.hapticsKey) as? Bool ?? true }

    private init() {
        // Ambient: respects the silent switch and never interrupts the user's music.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
    }

    /// Decodes every file the palette names, so the first touch is not late.
    func prewarm() {
        for names in palette.files.values { for n in names { _ = players(for: n) } }
    }

    func play(_ cue: Cue, volume: Float = 1) {
        guard enabled, let names = palette.files[cue], !names.isEmpty else { return }
        // Another app is playing (music, a call): a click from us must never cut into it.
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else { return }
        if cue == .tick || cue == .scroll {
            let now = Date.timeIntervalSinceReferenceDate
            guard now - lastTick > 0.04 else { return }
            lastTick = now
        }
        let i = rotation[cue, default: 0]
        rotation[cue] = i + 1
        play(file: names[i % names.count], volume: volume * (palette.gain[cue] ?? 1))
    }

    func play(file: String, volume: Float = 1, rate: Float = 1) {
        guard enabled else { return }
        let pool = players(for: file)
        guard let p = pool.first(where: { !$0.isPlaying }) ?? pool.first else { return }
        p.volume = min(1, volume * masterGain)
        p.rate = rate
        p.currentTime = 0
        p.play()
    }

    private func players(for name: String) -> [AVAudioPlayer] {
        if let c = cache[name] { return c }
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a") else { cache[name] = []; return [] }
        let pool = (0..<3).compactMap { _ -> AVAudioPlayer? in
            let p = try? AVAudioPlayer(contentsOf: url); p?.enableRate = true; p?.prepareToPlay(); return p
        }
        cache[name] = pool
        return pool
    }
}

/// Every touch answers twice: a sound from the palette and a pre-warmed / CoreHaptics tactile pulse.
enum Feedback {
    static func play(_ cue: Cue, volume: Float = 1) {
        KitHaptics.shared.triggerUIKit(for: cue)
        KitSound.shared.play(cue, volume: volume)
    }

    /// Plays a choreographed CoreHaptics physical signature (with optional sound cue).
    static func tactile(_ signature: HapticSignature, cue: Cue? = nil, volume: Float = 1) {
        KitHaptics.shared.play(signature)
        if let cue {
            KitSound.shared.play(cue, volume: volume)
        }
    }
}
