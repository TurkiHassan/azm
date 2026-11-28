import SwiftUI
import Observation

/// Holds a window of fixtures (three days back, a week ahead), the chosen day and league,
/// and refreshes from the database: every minute while a match is live or about to start,
/// every five otherwise, and whenever the app comes back to the front.
@MainActor
@Observable
final class MatchesStore {
    /// `sample`: no database configured, made-up fixtures (labelled). `none`: configured but
    /// nothing fetched yet (first launch, maybe offline): an honest empty state, never samples.
    enum Source { case sample, none, cache, live }

    var day: Date = Calendar.gregorian.startOfDay(for: .now)
    var league: League?

    private(set) var all: [Match] = []
    private(set) var source: Source = .sample
    private(set) var loading = false
    private(set) var failed = false
    @ObservationIgnored private var cachedAt: Date?

    init() {
        if let cached = Self.readCache() {
            all = cached.matches
            cachedAt = cached.savedAt
            source = .cache
        } else if Backend.isConfigured {
            source = .none
        } else {
            all = SampleFixtures.make()
        }
    }

    /// How fresh the scores are: the newest time the sync wrote a row (server clock).
    var dataAsOf: Date? {
        all.compactMap(\.updatedAt).max() ?? (source == .cache ? cachedAt : nil)
    }

    /// The sync writes every minute; ten minutes of silence means the live scores may be behind.
    var isStale: Bool {
        guard source != .sample, let at = dataAsOf else { return false }
        return Date.now.timeIntervalSince(at) > 600
    }

    /// Days shown in the strip.
    var days: [Date] {
        let cal = Calendar.gregorian
        let today = cal.startOfDay(for: .now)
        return (-3...7).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
    }

    func count(on day: Date) -> Int {
        all.filter { Calendar.gregorian.isDate($0.kickoff, inSameDayAs: day) && (league == nil || $0.league == league) }.count
    }

    /// The chosen day's matches, grouped by league in a fixed order.
    var groups: [(league: League, matches: [Match])] {
        let today = all.filter { Calendar.gregorian.isDate($0.kickoff, inSameDayAs: day) }
        return League.allCases
            .filter { league == nil || $0 == league }
            .compactMap { l in
                let ms = today.filter { $0.league == l }.sorted { $0.kickoff < $1.kickoff }
                return ms.isEmpty ? nil : (l, ms)
            }
    }

    /// Matches of the teams you follow: live first, then today's results, then what's next.
    func involving(_ teams: Set<String>) -> [Match] {
        guard !teams.isEmpty else { return [] }
        let cal = Calendar.gregorian
        let mine = all.filter { teams.contains($0.homeKey) || teams.contains($0.awayKey) }
        let live = mine.filter(\.isLive)
        let next = mine.filter { $0.status == .scheduled && $0.kickoff > .now }.sorted { $0.kickoff < $1.kickoff }
        let done = mine.filter { $0.status == .finished && cal.isDateInToday($0.kickoff) }
        return Array((live + done + next).prefix(4))
    }

    var anyLive: Bool { all.contains(where: \.isLive) }

    /// Poll fast while anything is live, or kicks off within ten minutes, or should have kicked
    /// off in the last three hours but isn't marked live yet.
    private var needsFastRefresh: Bool {
        let now = Date.now
        return all.contains { m in
            m.isLive || (m.status == .scheduled && m.kickoff > now.addingTimeInterval(-3 * 3600) && m.kickoff < now.addingTimeInterval(600))
        }
    }

    func load() async {
        guard Backend.isConfigured, !loading else { return }
        loading = true
        defer { loading = false }
        let cal = Calendar.gregorian
        let today = cal.startOfDay(for: .now)
        let start = cal.date(byAdding: .day, value: -3, to: today)!
        let end = cal.date(byAdding: .day, value: 8, to: today)!
        do {
            let fresh = try await Backend.fetchMatches(from: start, to: end)
            all = fresh
            source = .live
            failed = false
            Self.writeCache(fresh)
        } catch {
            failed = true
        }
    }

    /// Runs for as long as the page is on screen (`.task`), and stops when it leaves.
    func keepFresh() async {
        await load()
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(needsFastRefresh ? 60 : 300))
            if Task.isCancelled { break }
            await load()
        }
    }

    // MARK: Cache

    private struct Cached: Codable {
        let savedAt: Date
        let matches: [Match]
    }

    private static var cacheURL: URL {
        URL.cachesDirectory.appending(path: "azm-matches.json")
    }

    private static func readCache() -> Cached? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        return try? Backend.decoder.decode(Cached.self, from: data)
    }

    private static func writeCache(_ matches: [Match]) {
        guard let data = try? Backend.encoder.encode(Cached(savedAt: .now, matches: matches)) else { return }
        try? data.write(to: cacheURL, options: .atomic)
    }
}

extension Calendar {
    /// Fixtures run on the Gregorian calendar even when the phone uses Umm al-Qura.
    static var gregorian: Calendar { LangFormatters.gregorian }
}
