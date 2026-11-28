import SwiftUI

/// Choose the clubs to follow, from every team that appears in this window of fixtures.
struct TeamPicker: View {
    let matches: [Match]
    let favourites: FavouriteTeams
    @Environment(\.dismiss) private var dismiss

    private var byLeague: [(league: League, teams: [Team])] {
        League.allCases.compactMap { l in
            var seen = Set<String>()
            let teams = matches.filter { $0.league == l }
                .flatMap { [Team(name: $0.homeTeam, key: $0.homeKey, logo: $0.homeLogo),
                            Team(name: $0.awayTeam, key: $0.awayKey, logo: $0.awayLogo)] }
                .filter { seen.insert($0.key).inserted }
                .sorted { $0.name < $1.name }
            return teams.isEmpty ? nil : (l, teams)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(byLeague, id: \.league) { group in
                    SwiftUI.Section(group.league.title) {
                        ForEach(group.teams) { team in
                            Button {
                                Feedback.play(.toggle)
                                favourites.toggle(team.key)
                            } label: {
                                HStack(spacing: 10) {
                                    TeamBadge(name: team.name, logo: team.logo, size: 26)
                                    Text(team.name).font(AzmFont.body(15)).foregroundStyle(UF.ink)
                                    Spacer()
                                    Image(systemName: favourites.contains(team.key) ? "star.fill" : "star")
                                        .foregroundStyle(favourites.contains(team.key) ? AzmColor.gold : UF.muted)
                                        .contentTransition(.symbolEffect(.replace))
                                }
                            }
                            .accessibilityAddTraits(favourites.contains(team.key) ? .isSelected : [])
                        }
                    }
                }
            }
            .navigationTitle(T("فرقي", "My teams"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(T("تم", "Done")) { dismiss() }
                }
            }
        }
    }

    struct Team: Identifiable {
        let name: String
        /// The id when the data has one, so a renamed club stays followed.
        let key: String
        let logo: String?
        var id: String { key }
    }
}
