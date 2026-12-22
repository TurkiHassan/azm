import AVFoundation
import MediaPlayer
import Observation
import SwiftUI

/// Streams one episode at a time and keeps playing with the screen locked or the app in the
/// background (between sets, on the walk home). Remembers where you stopped in each episode,
/// and shows on the lock screen with its own skip buttons.
///
/// Audio session: from the first play until Stop the player holds `.playback` (spoken audio),
/// paused included. Releasing it on pause made iOS drop Azm as the Now Playing app, so a pause
/// from the lock screen could never be undone from there (seen on device, Nov 2026). Interface
/// sounds stay out of the user's music another way: KitSound skips them while other audio plays.
@MainActor
@Observable
final class PodcastPlayer {
    private(set) var episode: Episode?
    private(set) var isPlaying = false
    private(set) var position: Double = 0
    private(set) var duration: Double = 0
    private(set) var buffering = false
    /// Set when the stream can't be played (a removed file, no connection). Retry clears it.
    private(set) var failure: String?
    var rate: Float = 1 {
        didSet { if isPlaying { player.rate = rate }; publishNowPlaying() }
    }
    var showFull = false
    /// Sleep timer: stop at this time, or at the end of the current episode.
    private(set) var sleepAt: Date?
    private(set) var sleepAtEnd = false

    @ObservationIgnored private let player = AVPlayer()
    @ObservationIgnored private var timeObserver: Any?
    @ObservationIgnored private var statusObservation: NSKeyValueObservation?
    @ObservationIgnored private var itemStatusObservation: NSKeyValueObservation?
    @ObservationIgnored private var itemObservers: [NSObjectProtocol] = []
    @ObservationIgnored private var remoteTargets: [(MPRemoteCommand, Any)] = []
    @ObservationIgnored private var sleepTask: Task<Void, Never>?
    @ObservationIgnored private var artwork: MPMediaItemArtwork?
    @ObservationIgnored private var lastSaved: Double = 0

    static let rates: [Float] = [1, 1.25, 1.5, 2]
    private static let resumeKey = "azm.podcast.resume"

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        timeObserver = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600), queue: .main) { [weak self] t in
            MainActor.assumeIsolated { self?.tick(t.seconds) }
        }
        // Transport changes from anywhere (lock screen, a phone call, a stall) land here, and
        // the lock screen is told from here, so it always shows what the player is doing.
        statusObservation = player.observe(\.timeControlStatus) { [weak self] _, _ in
            Task { @MainActor in self?.transportChanged() }
        }
        wireRemote()
        setRemoteEnabled(false)
    }

    // MARK: Control

    func play(_ ep: Episode) {
        if episode?.id == ep.id {
            if !isPlaying || failure != nil { showFull = true }
            if failure != nil { retry() } else { toggle() }
            return
        }
        saveResume()
        episode = ep
        failure = nil
        position = Double(resumePoints[String(ep.id)] ?? 0)
        duration = Double(ep.seconds ?? 0)
        artwork = nil
        load(ep, at: position)
        loadArtwork(ep.artwork)
        setRemoteEnabled(true)
        publishNowPlaying()
        showFull = true
    }

    /// Builds a fresh item for the current episode at the saved position (a failed item can't
    /// be replayed).
    func retry() {
        guard let ep = episode else { return }
        failure = nil
        load(ep, at: position)
    }

    func toggle() {
        guard episode != nil else { return }
        if failure != nil { retry(); return }
        if isPlaying {
            player.pause()
            saveResume()
        } else {
            activateSession()
            player.playImmediately(atRate: rate)
        }
    }

    func skip(_ seconds: Double) {
        seek(to: min(max(0, position + seconds), duration > 0 ? duration : .greatestFiniteMagnitude))
    }

    func seek(to seconds: Double) {
        position = seconds
        player.seek(to: CMTime(seconds: seconds, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero)
        publishNowPlaying()
    }

    func stop() {
        saveResume()
        player.pause()
        clearItemObservers()
        player.replaceCurrentItem(with: nil)
        episode = nil
        failure = nil
        showFull = false
        setSleep(.off)
        setRemoteEnabled(false)
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        releaseSession()
    }

    func cycleRate() {
        let i = Self.rates.firstIndex(of: rate) ?? 0
        rate = Self.rates[(i + 1) % Self.rates.count]
    }

    /// Seconds already heard of an episode, for the progress hint in lists.
    func resumeSeconds(for ep: Episode) -> Int { resumePoints[String(ep.id)] ?? 0 }

    enum Sleep: Hashable { case off, minutes(Int), endOfEpisode }

    /// The deadline runs on its own clock, so a stalled stream (media time frozen) still stops.
    func setSleep(_ s: Sleep) {
        sleepTask?.cancel()
        sleepTask = nil
        switch s {
        case .off:
            sleepAt = nil; sleepAtEnd = false
        case .minutes(let m):
            let at = Date.now.addingTimeInterval(Double(m) * 60)
            sleepAt = at; sleepAtEnd = false
            sleepTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(at.timeIntervalSinceNow))
                guard !Task.isCancelled, let self else { return }
                self.sleepAt = nil
                self.sleepTask = nil
                if self.isPlaying { self.toggle() }
            }
        case .endOfEpisode:
            sleepAt = nil; sleepAtEnd = true
        }
    }

    // MARK: Internals

    private func load(_ ep: Episode, at start: Double) {
        clearItemObservers()
        let item = AVPlayerItem(url: ep.audio)
        let center = NotificationCenter.default
        itemObservers = [
            center.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.finished() }
            },
            center.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.failed() }
            },
        ]
        itemStatusObservation = item.observe(\.status) { [weak self] item, _ in
            let failed = item.status == .failed
            Task { @MainActor in if failed { self?.failed() } }
        }
        player.replaceCurrentItem(with: item)
        if start > 5 { player.seek(to: CMTime(seconds: start, preferredTimescale: 600)) }
        activateSession()
        player.playImmediately(atRate: rate)
    }

    private func clearItemObservers() {
        itemObservers.forEach(NotificationCenter.default.removeObserver)
        itemObservers = []
        itemStatusObservation?.invalidate()
        itemStatusObservation = nil
    }

    private func failed() {
        guard episode != nil, failure == nil else { return }
        player.pause()
        saveResume()
        failure = T("تعذّر تشغيل الحلقة. تحقّق من الاتصال وأعد المحاولة.", "This episode couldn't play. Check your connection and try again.")
        publishNowPlaying()
    }

    private func transportChanged() {
        let status = player.timeControlStatus
        buffering = status == .waitingToPlayAtSpecifiedRate
        let playing = status != .paused && episode != nil
        guard playing != isPlaying else { publishNowPlaying(); return }
        isPlaying = playing
        publishNowPlaying()
    }

    private func tick(_ seconds: Double) {
        guard episode != nil, seconds.isFinite else { return }
        position = seconds
        if let d = player.currentItem?.duration.seconds, d.isFinite, d > 0, abs(d - duration) > 1 {
            duration = d
            publishNowPlaying()
        }
        if abs(seconds - lastSaved) > 15 { saveResume() }
    }

    private func finished() {
        if let ep = episode { resumePoints[String(ep.id)] = nil }
        sleepAtEnd = false
        player.pause()
        position = 0
        player.seek(to: .zero)
        publishNowPlaying()
    }

    private func activateSession() {
        let s = AVAudioSession.sharedInstance()
        do {
            try s.setCategory(.playback, mode: .spokenAudio)
            try s.setActive(true)
        } catch {
            failure = T("تعذّر تشغيل الصوت الآن. أعد المحاولة بعد قليل.", "Audio isn't available right now. Try again in a moment.")
        }
    }

    /// Back to the app's own policy for interface sounds: quiet, mixing, never interrupting.
    /// Only on Stop: see the note on the type.
    private func releaseSession() {
        let s = AVAudioSession.sharedInstance()
        try? s.setActive(false, options: .notifyOthersOnDeactivation)
        try? s.setCategory(.ambient, options: [.mixWithOthers])
    }

    private var resumePoints: [String: Int] {
        get { UserDefaults.standard.dictionary(forKey: Self.resumeKey) as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: Self.resumeKey) }
    }

    private func saveResume() {
        guard let ep = episode else { return }
        lastSaved = position
        // Near the end counts as heard.
        resumePoints[String(ep.id)] = (duration > 0 && position > duration - 30) ? nil : Int(position)
    }

    // MARK: Lock screen

    /// Registered once for the app's lifetime (the player lives as long as the app); the tokens
    /// are kept, and the commands are switched off whenever there is no episode.
    private func wireRemote() {
        let c = MPRemoteCommandCenter.shared()
        func on(_ command: MPRemoteCommand, _ run: @escaping @MainActor (PodcastPlayer, MPRemoteCommandEvent) -> Void) {
            let token = command.addTarget { [weak self] event in
                guard let self else { return .noSuchContent }
                Task { @MainActor in run(self, event) }
                return .success
            }
            remoteTargets.append((command, token))
        }
        on(c.playCommand) { p, _ in if !p.isPlaying { p.toggle() } }
        on(c.pauseCommand) { p, _ in if p.isPlaying { p.toggle() } }
        on(c.togglePlayPauseCommand) { p, _ in p.toggle() }
        c.skipForwardCommand.preferredIntervals = [30]
        on(c.skipForwardCommand) { p, _ in p.skip(30) }
        c.skipBackwardCommand.preferredIntervals = [15]
        on(c.skipBackwardCommand) { p, _ in p.skip(-15) }
        on(c.changePlaybackPositionCommand) { p, e in
            if let e = e as? MPChangePlaybackPositionCommandEvent { p.seek(to: e.positionTime) }
        }
    }

    private func setRemoteEnabled(_ on: Bool) {
        remoteTargets.forEach { $0.0.isEnabled = on }
    }

    private func publishNowPlaying() {
        guard let ep = episode else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: ep.title,
            MPMediaItemPropertyArtist: ep.showTitle,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? Double(rate) : 0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        if let artwork { info[MPMediaItemPropertyArtwork] = artwork }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func loadArtwork(_ url: URL?) {
        let id = episode?.id
        // A cover drawn for the app wins over the show's own (see PodcastCovers).
        if let name = episode?.cover, let image = Pictures.ui(name) {
            artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            return
        }
        guard let url else { return }
        Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: data), episode?.id == id else { return }
            artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            publishNowPlaying()
        }
    }
}
