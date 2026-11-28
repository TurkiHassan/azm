import SwiftUI

/// The finish summary: what you did, the records you broke, and what moves up next time.
struct FinishView: View {
    var workout: Workout
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false
    @State private var burst = 0

    private var routine: Routine? { store.routine(workout.routineID) }

    var body: some View {
        ZStack(alignment: .top) {
            AzmBackground()
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(AzmColor.tealSoft).frame(width: 96, height: 96)
                        Image(systemName: "checkmark")
                            .font(.system(size: 38, weight: .bold))
                            .foregroundStyle(AzmColor.tealDeep)
                            .symbolEffect(.bounce, value: shown)
                    }
                    .padding(.top, 28)
                    .ufLift(shown)
                    VStack(spacing: 4) {
                        Text(T("أحسنت!", "Well done!")).font(AzmFont.display(28, .bold)).foregroundStyle(UF.ink)
                        Text(routine?.title ?? "").font(AzmFont.body(15)).foregroundStyle(UF.muted)
                    }
                    .ufRise(shown, delay: 0.08)

                    Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                        GridRow {
                            stat(T("المدة", "Time"), Fmt.clock(Int(workout.duration)), nil, "timer", AzmColor.teal)
                            stat(T("الحجم", "Volume"), num(workout.volume), T("كجم", "kg"), "scalemass", AzmColor.lilac)
                        }
                        GridRow {
                            stat(T("المجموعات", "Sets"), "\(workout.setsDone)", nil, "checklist", AzmColor.sky)
                            stat(T("السعرات", "Energy"), "\(workout.kcal(bodyWeight: store.bodyWeight))", T("تقديري", "est. kcal"), "flame", AzmColor.coral)
                        }
                    }
                    .ufLift(shown, delay: 0.14)

                    if !workout.records.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(T("أرقام قياسية جديدة", "New records"), systemImage: "trophy.fill")
                                .font(AzmFont.display(17, .bold)).foregroundStyle(UF.ink)
                                .labelStyle(TintedIconLabel(tint: AzmColor.gold))
                            ForEach(uniqueRecords, id: \.id) { mark in
                                HStack {
                                    Text(Catalogue.exercise(mark.exerciseID)?.title ?? "").font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink).lineLimit(1)
                                    Spacer()
                                    Text(mark.title).font(AzmFont.body(12)).foregroundStyle(UF.muted).lineLimit(1)
                                }
                            }
                        }
                        .softCard(padding: 16)
                        .ufLift(shown, delay: 0.2)
                    }

                    Text(T("حُفظ التمرين في سجلك على هذا الجهاز. الأوزان التالية تُحسب منه تلقائيًا.",
                           "Saved to your log on this device. Next targets are worked out from it."))
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        .multilineTextAlignment(.center)
                        .ufRise(shown, delay: 0.24)

                    Button { dismiss() } label: { Text(T("تم", "Done")) }
                        .buttonStyle(.azm)
                        .ufRise(shown, delay: 0.28)
                }
                .padding(.horizontal, AzmMetric.gutter)
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            StudioBurstOverlay(style: .festivalConfetti, trigger: burst)
                .frame(height: 420)
                .allowsHitTesting(false)
        }
        .onFirstAppear {
            shown = true
            if !workout.records.isEmpty { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { burst += 1 } }
        }
    }

    /// One line per exercise and kind, the strongest claim first.
    private var uniqueRecords: [RecordMark] {
        var seen = Set<String>()
        let order: [RecordMark.Kind] = [.weight, .e1rm, .reps, .volume]
        return workout.records.sorted { order.firstIndex(of: $0.kind)! < order.firstIndex(of: $1.kind)! }
            .filter { seen.insert($0.exerciseID).inserted }
    }

    private func stat(_ title: String, _ value: String, _ unit: String?, _ symbol: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
            Text(title).font(AzmFont.body(12)).foregroundStyle(UF.muted)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: value).font(AzmFont.number(22, .semibold)).foregroundStyle(UF.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                if let unit { Text(unit).font(AzmFont.body(11)).foregroundStyle(UF.muted).lineLimit(1) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .softCard(padding: 14, radius: 16)
        .accessibilityElement(children: .combine)
    }
}

struct TintedIconLabel: LabelStyle {
    var tint: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}
