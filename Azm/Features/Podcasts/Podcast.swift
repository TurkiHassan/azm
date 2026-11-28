import Foundation

/// A show from Apple's free podcast directory (iTunes Search API, no key).
struct PodcastShow: Codable, Identifiable, Hashable {
    let id: Int
    let title: String
    let author: String
    let artwork: URL?
    let genre: String?
    /// The Apple storefront the show was found in ("sa", "us"); its episodes come from there too.
    var storefront: String? = nil

    /// A cover drawn for the app, for shows whose own cover is a placeholder or a snapshot.
    var cover: String? { PodcastCovers.name(for: id) }
}

/// Covers generated with Codex (`Design/podcast-covers`) for shows we keep but whose own art
/// doesn't hold up beside the rest. Keyed by Apple's show id.
enum PodcastCovers {
    private static let byShow: [Int: String] = [
        1510090647: "cover-riyad",   // كتاب رياض الصالحين - صوتي
        1646569355: "cover-tajarib", // تجارب حياتية
    ]

    static func name(for show: Int?) -> String? {
        guard let show, let name = byShow[show], Pictures.ui(name) != nil else { return nil }
        return name
    }
}

/// One playable episode. `audio` is the show's own MP3/M4A, streamed directly.
struct Episode: Codable, Identifiable, Hashable {
    let id: Int
    var showID: Int?

    var cover: String? { PodcastCovers.name(for: showID) }
    let title: String
    let showTitle: String
    let artwork: URL?
    let audio: URL
    let seconds: Int?
    let date: Date?
    let summary: String?
}

/// The raw iTunes result: shows and episodes share one shape with optional fields.
struct ITunesItem: Decodable {
    let wrapperType: String?
    let kind: String?
    let collectionId: Int?
    let collectionName: String?
    let artistName: String?
    let artworkUrl600: String?
    let artworkUrl160: String?
    let primaryGenreName: String?
    let trackId: Int?
    let trackName: String?
    let episodeUrl: String?
    let trackTimeMillis: Int?
    let releaseDate: String?
    let description: String?
    let shortDescription: String?

    var show: PodcastShow? {
        guard let collectionId, let collectionName else { return nil }
        return PodcastShow(id: collectionId, title: Self.tidy(collectionName), author: artistName ?? "",
                           artwork: (artworkUrl600 ?? artworkUrl160).flatMap(URL.init(string:)),
                           genre: primaryGenreName)
    }

    /// Shows often pad their names for search: "تجارب حياتية|تطوير الذات", "… - صوتي".
    /// Keep the name itself.
    static func tidy(_ name: String) -> String {
        var t = name.split(separator: "|").first.map(String.init) ?? name
        for tail in [" - صوتي", " -صوتي"] where t.hasSuffix(tail) { t.removeLast(tail.count) }
        t = t.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? name : t
    }

    var episode: Episode? {
        guard kind == "podcast-episode" || wrapperType == "podcastEpisode",
              let trackId, let trackName, let episodeUrl, let audio = URL(string: episodeUrl) else { return nil }
        return Episode(id: trackId, showID: collectionId, title: trackName, showTitle: collectionName.map(Self.tidy) ?? "",
                       artwork: (artworkUrl600 ?? artworkUrl160).flatMap(URL.init(string:)),
                       audio: audio, seconds: trackTimeMillis.map { $0 / 1000 },
                       date: releaseDate.flatMap(Backend.parse),
                       summary: shortDescription ?? description)
    }
}

struct ITunesResponse: Decodable {
    let results: [ITunesItem]
}
