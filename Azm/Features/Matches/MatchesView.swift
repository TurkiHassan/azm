import SwiftUI

/// One page for the four leagues, laid out like a scores app: a slim day bar, league chips,
/// "My teams" first, then each league's matches one line apiece. The data lives in the
/// `matches` table; a change there reaches the page on its next refresh (a minute while live).
struct MatchesView: View {
    @Environment(AzmStore.self) private var store
    @Environment(\.scenePhase) private var phase
    @State private var matches = MatchesStore()
    @State private var favourites = FavouriteTeams()
    @State private var picking = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header
                dayBar
                leagueBar
                if matches.source == .sample { sampleNote }
                if matches.all.isEmpty && matches.source == .none {
                    firstLoad
                } else {
                    myTeams
                    fixtures
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .task { await matches.keepFresh() }
        .onChange(of: phase) { _, p in if p == .active { Task { await matches.load() } } }
        .onAppear { favourites.adoptIDs(from: matches.all) }
        .onChange(of: matches.all.count) { _, _ in favourites.adoptIDs(from: matches.all) }
        .refreshable { await matches.load() }
        .animation(.smooth(duration: 0.3), value: matches.day)
        .animation(.smooth(duration: 0.3), value: matches.league)
        .sheet(isPresented: $picking) {
            TeamPicker(matches: matches.all, favourites: favourites)
                .presented()
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(28)
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Header and bars

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(T("المباريات", "Matches"))
                    .font(AzmFont.display(30, .bold))
                    .foregroundStyle(UF.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(updatedLine)
                    .font(AzmFont.body(13))
                    .foregroundStyle(matches.failed || (matches.isStale && matches.anyLive) ? AzmColor.coralText : UF.muted)
                    .lineLimit(2)
            }
            Spacer()
            if matches.loading {
                ProgressView().frame(width: 44, height: 44)
            } else if Backend.isConfigured {
                SoftIconButton(symbol: "arrow.clockwise", label: T("تحديث", "Refresh")) {
                    Task { await matches.load() }
                }
            }
        }
        .padding(.horizontal, AzmMetric.gutter)
    }

    /// The time shown is when the scores were last written on the server, not when the phone
    /// asked; if that is old while a match is live, say the scores may be behind.
    private var updatedLine: String {
        let at = matches.dataAsOf.map { MatchRow.time.string(from: $0) }
        if matches.failed {
            if let at { return T("تعذّر التحديث · آخر نسخة من \(at)", "Couldn't refresh · last copy from \(at)") }
            return T("تعذّر التحديث", "Couldn't refresh")
        }
        guard let at else { return T("روشن، الأبطال، الإنجليزي، الإسباني", "Roshn, UCL, EPL, LaLiga") }
        if matches.isStale && matches.anyLive {
            return T("النتائج قد تكون متأخرة · آخر تحديث \(at)", "Scores may be behind · last updated \(at)")
        }
        return T("حُدّثت \(at)", "Updated \(at)")
    }

    /// First launch with the database configured, before anything has arrived.
    @ViewBuilder
    private var firstLoad: some View {
        VStack(spacing: 10) {
            if matches.failed {
                Image(systemName: "wifi.exclamationmark").font(.system(size: 26, weight: .light)).foregroundStyle(UF.muted)
                Text(T("لا اتصال بالإنترنت", "No internet connection"))
                    .font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink)
                Button(T("أعد المحاولة", "Try again")) { Task { await matches.load() } }
                    .font(AzmFont.body(13, .semibold)).frame(minHeight: 44)
            } else {
                ProgressView()
                Text(T("نجلب المباريات…", "Fetching matches…"))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }

    private var dayBar: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(matches.days, id: \.self) { d in
                        let on = Calendar.gregorian.isDate(d, inSameDayAs: matches.day)
                        Chip(title: dayTitle(d), count: matches.count(on: d), on: on) {
                            matches.day = d
                        }
                        .id(d)
                    }
                }
                .padding(.horizontal, AzmMetric.gutter)
            }
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo(matches.day, anchor: .center) }
        }
    }

    private var leagueBar: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                Chip(title: T("كل الدوريات", "All leagues"), on: matches.league == nil, quiet: true) { matches.league = nil }
                ForEach(League.allCases) { l in
                    Chip(title: l.short, on: matches.league == l, quiet: true) { matches.league = l }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
        }
        .scrollIndicators(.hidden)
    }

    private func dayTitle(_ d: Date) -> String {
        let cal = Calendar.gregorian
        if cal.isDateInToday(d) { return T("اليوم", "Today") }
        if cal.isDateInTomorrow(d) { return T("غدًا", "Tomorrow") }
        if cal.isDateInYesterday(d) { return T("أمس", "Yesterday") }
        return Self.shortDay.string(from: d)
    }

    private static var shortDay: DateFormatter { LangFormatters.date("EEE d") }

    private var sampleNote: some View {
        Label(T("بيانات تجريبية حتى تُربط قاعدة البيانات", "Sample data until the database is connected"),
              systemImage: "info.circle.fill")
            .font(AzmFont.body(12))
            .foregroundStyle(UF.ink.opacity(0.8))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AzmColor.amberSoft))
            .padding(.horizontal, AzmMetric.gutter)
    }

    // MARK: My teams

    @ViewBuilder
    private var myTeams: some View {
        let mine = matches.involving(favourites.names)
        if favourites.names.isEmpty {
            Button { picking = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "star.fill").foregroundStyle(AzmColor.gold)
                    Text(T("اختر فرقك لتظهر مبارياتها أولًا", "Pick your teams to see their matches first"))
                        .font(AzmFont.body(13, .medium)).foregroundStyle(UF.ink)
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold)).foregroundStyle(UF.muted)
                }
                .frame(minHeight: 44)
                .softCard(padding: 10, radius: 14)
            }
            .buttonStyle(UFPressStyle(scale: 0.98))
            .padding(.horizontal, AzmMetric.gutter)
        } else {
            Section(title: T("فرقي", "My teams"), symbol: "star.fill", tint: AzmColor.gold, iconTint: AzmColor.onAccent,
                    action: T("تعديل", "Edit"), onAction: { picking = true }) {
                if mine.isEmpty {
                    Text(T("لا مباريات لفرقك هذا الأسبوع", "No matches for your teams this week"))
                        .font(AzmFont.body(13)).foregroundStyle(UF.muted)
                        .frame(maxWidth: .infinity, minHeight: 44)
                } else {
                    rows(mine, showDay: true)
                }
            }
        }
    }

    // MARK: Fixtures

    @ViewBuilder
    private var fixtures: some View {
        let groups = matches.groups
        if groups.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "sportscourt").font(.system(size: 26, weight: .light)).foregroundStyle(UF.muted)
                Text(T("لا مباريات في هذا اليوم", "No matches on this day"))
                    .font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        } else {
            ForEach(groups, id: \.league) { group in
                Section(title: group.league.title, symbol: group.league.symbol, tint: group.league.tint,
                        live: group.matches.contains(where: \.isLive)) {
                    rows(group.matches, showDay: false)
                }
            }
        }
    }

    private func rows(_ list: [Match], showDay: Bool) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { i, m in
                if i > 0 { Divider().overlay(UF.line.opacity(0.7)) }
                VStack(spacing: 0) {
                    if showDay && !Calendar.gregorian.isDateInToday(m.kickoff) {
                        Text(dayTitle(Calendar.gregorian.startOfDay(for: m.kickoff)))
                            .font(AzmFont.body(10, .medium)).foregroundStyle(UF.muted)
                            .padding(.top, 6)
                    }
                    MatchRow(match: m, favourite: favourites.contains)
                }
            }
        }
    }
}

/// A league (or "My teams") block: a slim title line and its rows inside one card.
private struct Section<Content: View>: View {
    var title: String
    var symbol: String
    var tint: Color
    var iconTint: Color = .white
    var live = false
    var action: String? = nil
    var onAction: (() -> Void)? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(iconTint)
                    .frame(width: 22, height: 22)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(tint))
                    .accessibilityHidden(true)
                Text(title)
                    .font(AzmFont.body(14, .bold)).foregroundStyle(UF.ink)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                if live {
                    Circle().fill(MatchRow.live).frame(width: 6, height: 6)
                        .accessibilityLabel(T("مباشر", "Live"))
                }
                Spacer(minLength: 4)
                if let action, let onAction {
                    Button(action: onAction) {
                        Text(action).font(AzmFont.body(12, .semibold)).foregroundStyle(UF.accent)
                            .frame(minHeight: 32)
                    }
                }
            }
            .frame(minHeight: 32)
            Divider().overlay(UF.line)
            content
        }
        .softCard(padding: 14, radius: 16)
        .padding(.horizontal, AzmMetric.gutter)
    }
}

/// A small pill for days and leagues. Days carry a count; leagues are quieter when off.
private struct Chip: View {
    var title: String
    var count: Int? = nil
    var on: Bool
    var quiet = false
    var action: () -> Void

    var body: some View {
        Button {
            Feedback.play(.select)
            action()
        } label: {
            HStack(spacing: 4) {
                Text(title).font(AzmFont.body(12, on ? .bold : .medium)).lineLimit(1)
                if let count, count > 0 {
                    Text(verbatim: "\(count)")
                        .font(AzmFont.number(10, .semibold))
                        .foregroundStyle(on ? (quiet ? UF.accent : AzmColor.onAccent) : UF.muted)
                        .padding(.horizontal, 5).frame(minWidth: 16, minHeight: 16)
                        .background(Capsule().fill(on ? (quiet ? AzmColor.card : AzmColor.onAccent.opacity(0.18)) : AzmColor.track))
                }
            }
            .foregroundStyle(on ? (quiet ? UF.accent : AzmColor.onAccent) : UF.ink.opacity(0.8))
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background {
                Capsule().fill(on ? (quiet ? AzmColor.tealSoft : AzmColor.tealDeep) : AzmColor.card.opacity(0.8))
            }
            .overlay(Capsule().strokeBorder(UF.line.opacity(on ? 0 : 1), lineWidth: 0.75))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.95))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
