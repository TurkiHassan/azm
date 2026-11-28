import Foundation

/// Where the matches come from: the `azm_matches` table, read through Supabase's REST API with the
/// project's publishable key (read-only for that table).
/// Set `AzmSupabaseURL` and `AzmSupabaseKey` in project.yml (Info.plist). Until they're set,
/// the page shows the bundled sample fixtures and says so.
enum Backend {
    static var url: URL? {
        guard let s = Bundle.main.object(forInfoDictionaryKey: "AzmSupabaseURL") as? String,
              !s.isEmpty, let u = URL(string: s) else { return nil }
        return u
    }

    static var key: String? {
        guard let k = Bundle.main.object(forInfoDictionaryKey: "AzmSupabaseKey") as? String, !k.isEmpty else { return nil }
        return k
    }

    static var isConfigured: Bool { url != nil && key != nil }

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { decoder in
            let s = try decoder.singleValueContainer().decode(String.self)
            if let date = parse(s) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Bad date \(s)"))
        }
        return d
    }()

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    /// Postgres sends `2026-11-28T14:20:00+00:00`, sometimes with fractional seconds.
    static func parse(_ s: String) -> Date? {
        let plain = ISO8601DateFormatter()
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return fractional.date(from: s) ?? plain.date(from: s)
    }

    /// GET /rest/v1/matches for a window of days, oldest first.
    static func fetchMatches(from start: Date, to end: Date) async throws -> [Match] {
        guard let url, let key else { throw URLError(.userAuthenticationRequired) }
        var comps = URLComponents(url: url.appending(path: "rest/v1/azm_matches"), resolvingAgainstBaseURL: false)!
        let iso = ISO8601DateFormatter()
        comps.queryItems = [
            .init(name: "select", value: "*"),
            .init(name: "kickoff", value: "gte.\(iso.string(from: start))"),
            .init(name: "and", value: "(kickoff.lt.\(iso.string(from: end)))"),
            .init(name: "order", value: "kickoff.asc"),
        ]
        var req = URLRequest(url: comps.url!, timeoutInterval: 15)
        req.setValue(key, forHTTPHeaderField: "apikey")
        // A publishable key (sb_publishable_…) is not a JWT and goes in `apikey` alone;
        // a legacy anon key also rides as the bearer.
        if !key.hasPrefix("sb_") { req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        req.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(Lossy<Match>.self, from: data).items
    }
}
