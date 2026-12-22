import SwiftUI

/// The finish summary: what you did, the records you broke, and what moves up next time.
struct FinishView: View {
    var workout: Workout
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var burst = 0

    var body: some View {
        ZStack(alignment: .top) {
            AzmBackground()
            ScrollView {
                VStack(spacing: 18) {
                    Label(T("أحسنت، اكتملت حصّتك", "Workout complete"), systemImage: "checkmark.circle.fill")
                        .font(AzmFont.display(26, .bold)).foregroundStyle(UF.ink)
                        .labelStyle(TintedIconLabel(tint: UF.accent))
                        .padding(.top, 28)
                        .ufRise(shown)
                    if let lead = LeadLift.logged(workout) { heaviest(lead).ufLift(shown, delay: 0.03) }
                    SessionSummary(workout: workout)
                        .ufLift(shown, delay: 0.05)
                    HStack(spacing: 12) {
                        stat(T("السعرات المقدّرة", "Est. energy"), "\(workout.kcal(bodyWeight: store.bodyWeight))", T("سعرة", "kcal"), "flame.fill", AzmColor.coral)
                        stat(T("أرقام قياسية", "Records"), "\(workout.records.count)", nil, "trophy.fill", AzmColor.gold)
                    }.ufLift(shown, delay: 0.1)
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
                        .accessibilityIdentifier("summary.done")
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
            if !reduced && !workout.records.isEmpty { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { burst += 1 } }
        }
    }

    /// The lift to remember today by, loaded as it was. A record adds its gold plate.
    private func heaviest(_ lead: LeadLift) -> some View {
        let amount = Amount(lead), record = workout.records.contains { $0.exerciseID == lead.exercise.id }
        return VStack(spacing: 2) {
            ToolStage(load: lead.load, gold: record)
                .frame(height: AzmMetric.sessionStage)
                .padding(.horizontal, -AzmMetric.gutter)
                .environment(\.layoutDirection, .leftToRight)
            Text(record ? T("رقم قياسي جديد", "New record") : T("أفضل مجموعة اليوم", "Best set today"))
                .font(AzmFont.body(14, .semibold)).foregroundStyle(record ? AzmColor.gold : UF.accent)
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(verbatim: amount.value).font(AzmFont.number(60, .bold)).foregroundStyle(UF.ink)
                Text(amount.unit).font(AzmFont.body(17, .semibold)).foregroundStyle(UF.muted)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            Text(lead.exercise.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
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
