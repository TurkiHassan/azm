import SwiftUI

/// One exercise: how to do it (openGym's catalogue text, in Arabic), what it works, and your
/// own history with it: the estimated 1RM curve and your best sets.
struct ExerciseDetailView: View {
    var exercise: Exercise
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false
    @State private var selected = 0

    private var series: [(date: Date, value: Double)] { store.e1rmSeries(exercise.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Spacer()
                }
                Picture(name: exercise.thumb, fallback: AzmColor.tealSoft)
                    .frame(height: 220)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: AzmColor.shadow.opacity(0.12), radius: 16, y: 8)
                    .ufLift(shown)
                VStack(alignment: .leading, spacing: 8) {
                    Text(exercise.title)
                        .font(AzmFont.display(26, .bold)).foregroundStyle(UF.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    FlowChips(items: [exercise.targetTitle, exercise.equipmentTitle] + exercise.secondary.prefix(2).map(Muscle.title))
                }
                .ufRise(shown, delay: 0.06)

                if !exercise.summary.isEmpty {
                    Text(exercise.summary)
                        .font(AzmFont.body(15)).foregroundStyle(UF.ink.opacity(0.85))
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .ufRise(shown, delay: 0.1)
                }

                if series.count >= 2 { strengthCard.ufLift(shown, delay: 0.14) }

                VStack(alignment: .leading, spacing: 12) {
                    Text(T("طريقة الأداء", "How to do it")).font(AzmFont.display(18, .bold)).foregroundStyle(UF.ink)
                    ForEach(Array(exercise.instructions.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text(verbatim: "\(i + 1)")
                                .font(AzmFont.number(12, .bold)).foregroundStyle(AzmColor.tealDeep)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(AzmColor.tealSoft))
                            Text(step)
                                .font(AzmFont.body(15)).foregroundStyle(UF.ink)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .softCard(padding: 18)
                .ufLift(shown, delay: 0.18)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground(tone: .cool))
        .qaInsets()
        .onFirstAppear {
            selected = max(0, series.count - 1)
            shown = true
        }
    }

    private var strengthCard: some View {
        let recent = Array(series.suffix(8))
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("1RM التقديري", "Estimated 1RM")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: Fmt.kg((recent.last?.value ?? 0).rounded()))
                            .font(AzmFont.number(30, .semibold)).foregroundStyle(UF.ink)
                        Text(T("كجم", "kg")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
                Spacer()
                if let first = recent.first?.value, let last = recent.last?.value, first > 0 {
                    let pct = (last - first) / first * 100
                    Label { Text(verbatim: num(abs(pct), 0) + "%") } icon: { Image(systemName: pct >= 0 ? "arrow.up.right" : "arrow.down.right") }
                        .labelStyle(.titleAndIcon)
                        .font(AzmFont.number(12, .semibold))
                        .foregroundStyle(pct >= 0 ? UF.accent : AzmColor.coralText)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(pct >= 0 ? AzmColor.tealSoft : AzmColor.coralSoft))
                }
            }
            TrendChart(values: recent.map(\.value), labels: recent.map { Fmt.monthDay($0.date).components(separatedBy: " ").first ?? "" },
                       tint: AzmColor.teal, format: { Fmt.kg($0.rounded()) }, selected: $selected)
                .frame(height: 150)
            Text(T("تقدير إبلي من أفضل مجموعة في كل حصة.", "Epley estimate from the best set of each session."))
                .font(AzmFont.body(11)).foregroundStyle(UF.muted)
        }
        .softCard(padding: 18)
        .onAppear { selected = min(selected, recent.count - 1) }
    }
}

/// Wrapping row of small soft tags.
struct FlowChips: View {
    var items: [String]
    var body: some View {
        var seen = Set<String>()
        let unique = items.filter { seen.insert($0).inserted }
        FlowLayout(spacing: 6) {
            ForEach(unique, id: \.self) { item in
                Text(item)
                    .font(AzmFont.body(12, .medium)).foregroundStyle(UF.ink.opacity(0.75))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(AzmColor.card.opacity(0.75)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.8), lineWidth: 0.75))
                    .lineLimit(1)
            }
        }
    }
}

/// Lays children in rows, wrapping to the next row when the width runs out.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { y += row + spacing; x = 0; row = 0 }
            x += s.width + spacing; row = max(row, s.height); widest = max(widest, x - spacing)
        }
        return CGSize(width: min(width, widest), height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > bounds.width { y += row + spacing; x = 0; row = 0 }
            v.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), proposal: ProposedViewSize(s))
            x += s.width + spacing; row = max(row, s.height)
        }
    }
}
