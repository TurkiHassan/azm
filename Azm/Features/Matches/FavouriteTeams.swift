import SwiftUI
import Observation

/// The clubs you follow, kept on the phone by name (the database stores names in Arabic).
@MainActor
@Observable
final class FavouriteTeams {
    private static let key = "azm.matches.favourites"

    private(set) var names: Set<String>

    init() {
        names = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
    }

    func contains(_ team: String) -> Bool { names.contains(team) }

    /// Favourites saved by name before rows carried team ids: swap each for its id once a
    /// fetched match shows which id that name belongs to.
    func adoptIDs(from matches: [Match]) {
        var changed = false
        for m in matches {
            for (name, id) in [(m.homeTeam, m.homeId), (m.awayTeam, m.awayId)] {
                if let id, names.contains(name) {
                    names.remove(name); names.insert(id); changed = true
                }
            }
        }
        if changed { UserDefaults.standard.set(Array(names), forKey: Self.key) }
    }

    func toggle(_ team: String) {
        if names.contains(team) { names.remove(team) } else { names.insert(team) }
        UserDefaults.standard.set(Array(names), forKey: Self.key)
    }
}
