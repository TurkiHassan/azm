import SwiftUI

/// The four competitions the matches page follows. The raw value is the `league` column in the database.
enum League: String, Codable, CaseIterable, Identifiable, Hashable {
    case rsl, ucl, epl, laliga

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rsl: T("دوري روشن السعودي", "Saudi Pro League")
        case .ucl: T("دوري أبطال أوروبا", "Champions League")
        case .epl: T("الدوري الإنجليزي", "Premier League")
        case .laliga: T("الدوري الإسباني", "LaLiga")
        }
    }

    var short: String {
        switch self {
        case .rsl: T("روشن", "Roshn")
        case .ucl: T("الأبطال", "UCL")
        case .epl: T("الإنجليزي", "EPL")
        case .laliga: T("الإسباني", "LaLiga")
        }
    }

    var symbol: String {
        switch self {
        case .rsl: "star.fill"
        case .ucl: "trophy.fill"
        case .epl: "crown.fill"
        case .laliga: "flame.fill"
        }
    }

    var tint: Color {
        switch self {
        case .rsl: Color(hex: 0x14836A)
        case .ucl: Color(hex: 0x2F5BD3)
        case .epl: Color(hex: 0x5B2A86)
        case .laliga: Color(hex: 0xE0474C)
        }
    }
}

/// One row of the `matches` table.
struct Match: Codable, Identifiable, Hashable {
    enum Status: String, Codable {
        case scheduled, live, halftime, finished, postponed
    }

    let id: Int
    let league: League
    let homeTeam: String
    let awayTeam: String
    let homeLogo: String?
    let awayLogo: String?
    let kickoff: Date
    let status: Status
    let homeScore: Int?
    let awayScore: Int?
    let minute: Int?
    let round: String?
    let venue: String?
    /// Stable source ids ("espn:817"), absent in sample data and in rows from before they existed.
    var homeId: String? = nil
    var awayId: String? = nil
    /// When the sync last wrote this row: how fresh the score is, not when the app fetched it.
    var updatedAt: Date? = nil

    /// What favourites are keyed on: the id when there is one, the name otherwise.
    var homeKey: String { homeId ?? homeTeam }
    var awayKey: String { awayId ?? awayTeam }

    var isLive: Bool { status == .live || status == .halftime }
    var hasScore: Bool { homeScore != nil && awayScore != nil && status != .scheduled && status != .postponed }
}

/// Decodes a list and drops rows it can't read (a new league code, a malformed row)
/// instead of failing the whole page.
struct Lossy<Element: Decodable>: Decodable {
    let items: [Element]

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var out: [Element] = []
        while !container.isAtEnd {
            if let item = try? container.decode(Element.self) {
                out.append(item)
            } else {
                _ = try? container.decode(Skip.self)
            }
        }
        items = out
    }

    private struct Skip: Decodable {}
}
