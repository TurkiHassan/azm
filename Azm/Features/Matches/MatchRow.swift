import SwiftUI

/// One line per match, as in a scores app: home name and crest on the leading side, the time
/// (or score and minute) in the middle, away crest and name on the trailing side.
struct MatchRow: View {
    var match: Match
    /// Asked with a team key (`Match.homeKey`/`awayKey`), not a display name.
    var favourite: (String) -> Bool = { _ in false }
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                // Very large text: each team on its own line under the time, nothing squeezed.
                VStack(spacing: 6) {
                    center
                    team(match.homeTeam, key: match.homeKey, logo: match.homeLogo)
                    team(match.awayTeam, key: match.awayKey, logo: match.awayLogo)
                }
                .padding(.vertical, 8)
            } else {
                HStack(spacing: 8) {
                    name(match.homeTeam, key: match.homeKey, alignment: .trailing)
                    TeamBadge(name: match.homeTeam, logo: match.homeLogo, size: 26)
                    center.frame(width: 76)
                    TeamBadge(name: match.awayTeam, logo: match.awayLogo, size: 26)
                    name(match.awayTeam, key: match.awayKey, alignment: .leading)
                }
                .frame(minHeight: 52)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityValue(statusSpoken)
    }

    private func team(_ team: String, key: String, logo: String?) -> some View {
        HStack(spacing: 8) {
            TeamBadge(name: team, logo: logo, size: 26)
            name(team, key: key, alignment: .leading)
        }
    }

    private func name(_ team: String, key: String, alignment: Alignment) -> some View {
        Text(team)
            .font(AzmFont.body(14, favourite(key) ? .bold : .medium))
            .foregroundStyle(favourite(key) ? UF.accent : UF.ink)
            .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
            .minimumScaleFactor(0.65)
            .frame(maxWidth: .infinity, alignment: alignment)
    }

    @ViewBuilder
    private var center: some View {
        VStack(spacing: 1) {
            if match.hasScore, let h = match.homeScore, let a = match.awayScore {
                HStack(spacing: 6) {
                    Text(verbatim: "\(h)")
                    Text(verbatim: "-").foregroundStyle(UF.muted)
                    Text(verbatim: "\(a)")
                }
                .font(AzmFont.number(18, .bold))
                .foregroundStyle(match.isLive ? Self.live : UF.ink)
                .contentTransition(.numericText())
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(Self.clock.string(from: match.kickoff))
                        .font(AzmFont.number(17, .semibold))
                    Text(Self.meridiem.string(from: match.kickoff))
                        .font(AzmFont.body(10, .medium))
                        .foregroundStyle(UF.muted)
                }
                .foregroundStyle(match.status == .postponed ? UF.muted : UF.ink)
                .strikethrough(match.status == .postponed)
            }
            status
        }
    }

    @ViewBuilder
    private var status: some View {
        switch match.status {
        case .live:
            Text(match.minute.map { "\($0)'" } ?? T("مباشر", "Live"))
                .font(AzmFont.number(10, .semibold))
                .foregroundStyle(Self.live)
        case .halftime:
            Text(T("استراحة", "HT")).font(AzmFont.body(10, .semibold)).foregroundStyle(Self.live)
        case .finished:
            Text(T("انتهت", "FT")).font(AzmFont.body(10, .medium)).foregroundStyle(UF.muted)
        case .postponed:
            Text(T("مؤجلة", "Postponed")).font(AzmFont.body(10, .medium)).foregroundStyle(AzmColor.coralText)
        case .scheduled:
            EmptyView()
        }
    }

    private var spoken: String {
        if match.hasScore, let h = match.homeScore, let a = match.awayScore {
            return "\(match.homeTeam) \(h)، \(match.awayTeam) \(a)"
        }
        return "\(match.homeTeam) \(T("ضد", "versus")) \(match.awayTeam)، \(Self.time.string(from: match.kickoff))"
    }

    /// What the time column says, for VoiceOver: live and the minute, half-time, full time…
    private var statusSpoken: String {
        switch match.status {
        case .live: match.minute.map { T("مباشر، الدقيقة \($0)", "Live, minute \($0)") } ?? T("مباشر", "Live")
        case .halftime: T("استراحة بين الشوطين", "Half-time")
        case .finished: T("انتهت", "Full time")
        case .postponed: T("مؤجلة", "Postponed")
        case .scheduled: ""
        }
    }

    static let live = Color(hex: 0xE0474C)

    static var time: DateFormatter { LangFormatters.date("h:mm a") }
    static var clock: DateFormatter { LangFormatters.date("h:mm") }
    static var meridiem: DateFormatter { LangFormatters.date("a") }
    static var weekday: DateFormatter { LangFormatters.date("EEEE") }
}
