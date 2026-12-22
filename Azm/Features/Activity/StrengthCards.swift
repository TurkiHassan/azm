import SwiftUI

/// Estimated 1RM for the big lifts you actually train, each with its trend since you started.
struct StrengthCard: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router

    private var lifts: [Exercise] {
        let candidates = ["0043", "0025", "0085", "0027", "0047", "2330", "0426", "0739", "1760", "0293"]
        return candidates.compactMap(Catalogue.exercise).filter { store.e1rmSeries($0.id).count >= 2 }.prefix(4).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(T("قوّتك التقديرية", "Estimated strength")).font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
            if lifts.isEmpty {
                Text(T("سجّل حصتين لأي تمرين أساسي ليظهر منحنى قوّتك هنا.", "Log two sessions of a main lift to see its strength curve here."))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
            ForEach(lifts) { ex in
                let s = store.e1rmSeries(ex.id)
                let first = s.first?.value ?? 0, last = s.last?.value ?? 0
                Button { router.open(.exercise(ex.id)) } label: {
                    HStack(spacing: 12) {
                        ExerciseThumb(exercise: ex, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ex.title).font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink)
                                .lineLimit(2).minimumScaleFactor(0.9)
                                .fixedSize(horizontal: false, vertical: true)
                            if first > 0 {
                                Text(verbatim: (last > first ? "+" : "") + Fmt.kg((last - first).rounded()) + " " + T("كجم منذ البداية", "kg since start"))
                                    .font(AzmFont.body(11)).foregroundStyle(UF.accent).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 6)
                        VStack(alignment: .trailing, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                Text(verbatim: Fmt.kg(last.rounded())).font(AzmFont.number(17, .semibold)).foregroundStyle(UF.ink)
                                Text(T("كجم", "kg")).font(AzmFont.body(10)).foregroundStyle(UF.muted)
                            }
                            Sparkline(values: s.suffix(10).map(\.value))
                                .frame(width: 52, height: 16)
                        }
                        .fixedSize()
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(UFPressStyle(scale: 0.98))
            }
        }
        .softCard(padding: 18)
    }
}

/// A thin trend line, left to right.
struct Sparkline: View {
    var values: [Double]
    var tint: Color = AzmColor.teal

    var body: some View {
        GeometryReader { geo in
            let lo = values.min() ?? 0, hi = max(values.max() ?? 1, lo + 0.001)
            Path { p in
                for (i, v) in values.enumerated() {
                    let pt = CGPoint(x: geo.size.width * CGFloat(i) / CGFloat(max(1, values.count - 1)),
                                     y: geo.size.height * (1 - CGFloat((v - lo) / (hi - lo))))
                    i == 0 ? p.move(to: pt) : p.addLine(to: pt)
                }
            }
            .stroke(tint, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// Work sets per muscle over the last seven days, against a 10–20 set weekly guide.
struct MuscleCard: View {
    @Environment(AzmStore.self) private var store

    var body: some View {
        let rows = Array(store.weeklyMuscleSets.prefix(7))
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(T("العضلات هذا الأسبوع", "Muscles this week")).font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
                Spacer()
                Text(T("مجموعات عمل", "work sets")).font(AzmFont.body(11)).foregroundStyle(UF.muted)
            }
            if rows.isEmpty {
                Text(T("لا مجموعات في آخر سبعة أيام.", "No sets in the last seven days."))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
            ForEach(rows, id: \.muscle) { row in
                HStack(spacing: 10) {
                    Text(Muscle.title(row.muscle)).font(AzmFont.body(13)).foregroundStyle(UF.ink)
                        .frame(width: 92, alignment: .leading).lineLimit(1).minimumScaleFactor(0.8)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(AzmColor.track.opacity(0.7))
                            Capsule()
                                .fill(row.sets >= 10 ? AzmColor.teal : AzmColor.amber)
                                .frame(width: geo.size.width * min(1, CGFloat(row.sets) / 20))
                        }
                    }
                    .frame(height: 8)
                    Text(verbatim: "\(row.sets)").font(AzmFont.number(13, .semibold)).foregroundStyle(UF.ink).frame(width: 24)
                }
                .accessibilityElement(children: .combine)
            }
            if !rows.isEmpty {
                Text(T("الأخضر يعني 10 مجموعات أو أكثر، وهو نطاق شائع للنمو العضلي.", "Teal means 10 sets or more, a common range for muscle growth."))
                    .font(AzmFont.body(11)).foregroundStyle(UF.muted)
            }
        }
        .softCard(padding: 18)
    }
}

/// Records, one row per lift (newest first): the heaviest weight, with the best estimated 1RM beside it.
struct RecordsCard: View {
    @Environment(AzmStore.self) private var store

    private struct Row: Identifiable { let id: String; let date: Date; let weight: Double; let e1rm: Double }

    private var rows: [Row] {
        var order: [String] = []
        var latest: [String: Date] = [:], weight: [String: Double] = [:], e1rm: [String: Double] = [:]
        for (date, mark) in store.allRecords {
            if latest[mark.exerciseID] == nil { order.append(mark.exerciseID); latest[mark.exerciseID] = date }
            switch mark.kind {
            case .weight: weight[mark.exerciseID] = max(weight[mark.exerciseID] ?? 0, mark.value)
            case .e1rm: e1rm[mark.exerciseID] = max(e1rm[mark.exerciseID] ?? 0, mark.value)
            default: break
            }
        }
        return order.compactMap { id in
            guard let w = weight[id] ?? e1rm[id], let d = latest[id] else { return nil }
            return Row(id: id, date: d, weight: weight[id] ?? w, e1rm: e1rm[id] ?? 0)
        }
    }

    private var thisMonth: Int {
        let since = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .now
        return store.allRecords.filter { $0.date >= since && $0.mark.kind == .weight }.count
    }

    var body: some View {
        let list = Array(rows.prefix(6))
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label(T("أرقامي القياسية", "My records"), systemImage: "trophy.fill")
                    .labelStyle(TintedIconLabel(tint: AzmColor.gold))
                    .font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
                Spacer()
                if thisMonth > 0 {
                    Text(T("\(thisMonth) وزنًا جديدًا هذا الشهر", "\(thisMonth) new weights this month"))
                        .font(AzmFont.body(11, .medium)).foregroundStyle(UF.muted)
                }
            }
            if list.isEmpty {
                Text(T("أول رقم قياسي يأتي من ثاني حصة لأي تمرين.", "Your first record comes from the second session of any move."))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
            ForEach(list) { row in
                HStack(spacing: 10) {
                    IconTile(symbol: "trophy.fill", tint: AzmColor.amber, fill: AzmColor.amberSoft, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Catalogue.exercise(row.id)?.title ?? "").font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink).lineLimit(1)
                        Text(verbatim: (row.e1rm > 0 ? T("1RM تقديري ", "est. 1RM ") + Fmt.kg(row.e1rm.rounded()) + " · " : "") + Fmt.monthDay(row.date))
                            .font(AzmFont.body(11)).foregroundStyle(UF.muted).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(verbatim: Fmt.kg(row.weight)).font(AzmFont.number(16, .semibold)).foregroundStyle(UF.ink)
                        Text(T("كجم", "kg")).font(AzmFont.body(10)).foregroundStyle(UF.muted)
                    }
                    .fixedSize()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .softCard(padding: 18)
    }
}
