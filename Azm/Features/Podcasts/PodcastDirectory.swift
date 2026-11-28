import Foundation

/// Reads Apple's public podcast directory. Free, no account or key; the audio itself
/// streams from each show's own host.
enum PodcastDirectory {
    /// A shelf on the podcasts page: a hand-picked list of shows by their Apple id, kept in
    /// this order. Picked from Apple's Saudi and US charts, so every show is current and has
    /// a proper cover; free-text search filled shelves with near-misses ("رياض" for "رياضة").
    struct Shelf: Identifiable, Hashable {
        let id: String
        let title: String
        let shows: [Int]
    }

    static var shelves: [Shelf] { [
        Shelf(id: "sport", title: T("رياضة", "Sport"),
              shows: [1608291997, 1759772363, 6811625746, 6817742763, 1474390722, 1702702872, 1719615017, 1835867175]),
        Shelf(id: "football", title: T("كرة عالمية بالإنجليزية", "World football"),
              shows: [1701022490, 1488521447, 261291929, 1227699368]),
        Shelf(id: "fitness", title: T("لياقة وصحة", "Fitness and health"),
              shows: [1579073910, 1545953110, 1688175199, 1761759099, 1529095496]),
        Shelf(id: "history", title: T("تاريخ", "History"),
              shows: [1445741553, 1505875456, 1741176804, 1480610796, 1535591764, 1861737807, 6798300725, 1537788786]),
        Shelf(id: "english", title: T("تعلّم الإنجليزية", "Learn English"),
              shows: [262026947, 1742967932, 751574016, 1556878879, 1459642847, 1662221603, 312059190]),
        Shelf(id: "ai", title: T("الذكاء الاصطناعي", "Artificial intelligence"),
              shows: [1528594034, 1476316441, 1434243584, 1680633614, 1186480811, 1502782720]),
        Shelf(id: "curious", title: T("مواضيع شيقة", "Curious minds"),
              shows: [1847596356, 152249110, 1028908750, 325404506, 1554578197, 1051557000, 523121474]),
        Shelf(id: "mind", title: T("تطوير الذات", "Mindset"),
              shows: [1768661838, 1441541756, 1646569355, 1450994021, 1646101002]),
        Shelf(id: "reading", title: T("قراءات", "Readings"),
              shows: [1510090647]),
    ] }

    /// Shows kept out of the app wherever they turn up, search included (matched on title or host).
    private static let hidden = ["أحمد السيد"]

    private static var country: String { Lang.current == .ar ? "sa" : "us" }

    static func shelf(_ shelf: Shelf) async throws -> [PodcastShow] {
        var c = URLComponents(string: "https://itunes.apple.com/lookup")!
        c.queryItems = [
            .init(name: "id", value: shelf.shows.map(String.init).joined(separator: ",")),
            .init(name: "country", value: "sa"),
        ]
        let found = Dictionary(try await get(c.url!).compactMap(\.show).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return shelf.shows.compactMap { found[$0] }.filter(allowed).map { var s = $0; s.storefront = "sa"; return s }
    }

    static func search(_ term: String, limit: Int = 20) async throws -> [PodcastShow] {
        var c = URLComponents(string: "https://itunes.apple.com/search")!
        c.queryItems = [
            .init(name: "media", value: "podcast"),
            .init(name: "term", value: term),
            .init(name: "country", value: country),
            .init(name: "limit", value: String(limit)),
        ]
        let items = try await get(c.url!)
        let store = country
        var seen = Set<Int>()
        return items.compactMap(\.show).filter { seen.insert($0.id).inserted }.filter(allowed)
            .map { var s = $0; s.storefront = store; return s }
    }

    static func episodes(of show: PodcastShow, limit: Int = 40) async throws -> [Episode] {
        var c = URLComponents(string: "https://itunes.apple.com/lookup")!
        c.queryItems = [
            .init(name: "id", value: String(show.id)),
            .init(name: "entity", value: "podcastEpisode"),
            .init(name: "country", value: show.storefront ?? "sa"),
            .init(name: "limit", value: String(limit)),
        ]
        return try await get(c.url!).compactMap(\.episode)
    }

    private static func allowed(_ show: PodcastShow) -> Bool {
        !hidden.contains { show.title.contains($0) || show.author.contains($0) }
    }

    private static func get(_ url: URL) async throws -> [ITunesItem] {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(ITunesResponse.self, from: data).results
    }
}
