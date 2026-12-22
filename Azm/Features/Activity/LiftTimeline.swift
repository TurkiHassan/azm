import SwiftUI

/// One lift through time. The bar carries the best set of a session; dragging along the line under it
/// loads and unloads the plates from the first session to the latest.
struct LiftTimeline: View {
    let lifts: [LiftHistory]
    @State private var picked: String?
    /// The session on the bar; nil means the latest.
    @State private var at: Int?
    @State private var dragging = false
    @State private var replay: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var lift: LiftHistory { lifts.first { $0.id == picked } ?? lifts[0] }

    var body: some View {
        let lift = lift, last = lift.steps.count - 1, index = min(at ?? last, last), step = lift.steps[index]
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(T("تاريخ البار", "The bar’s history")).font(AzmFont.display(19)).foregroundStyle(UF.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if step.sample { SampleBadge() }
            }
            chips
            ToolStage(load: step.load, gold: step.record, muted: dragging)
                .frame(height: AzmMetric.stageMin)
                .padding(.horizontal, -AzmMetric.gutter)
                .environment(\.layoutDirection, .leftToRight)
            words(lift, step, index)
            LiftLine(lift: lift, selected: index) { i, held in
                replay?.cancel(); replay = nil
                dragging = held
                guard i != index else { return }
                Feedback.play(.tick)
                at = i
            }
            .frame(height: 64)
            HStack {
                Text(verbatim: Fmt.monthDay(lift.steps[0].date))
                Spacer()
                Text(verbatim: Fmt.monthDay(lift.steps[last].date))
            }
            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
            // Time runs left to right, like every chart in the app.
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
        .onDisappear { replay?.cancel(); replay = nil }
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(lifts.prefix(8)) { item in
                    FilterChip(title: item.exercise.title, on: item.id == lift.id) {
                        replay?.cancel(); replay = nil
                        picked = item.id; at = nil
                    }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -AzmMetric.gutter)
    }

    private func words(_ lift: LiftHistory, _ step: LiftHistory.Step, _ index: Int) -> some View {
        let amount = Amount(step.load, weight: step.weight)
        return HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(step.record ? T("رقم قياسي · \(Fmt.monthDay(step.date))", "Record · \(Fmt.monthDay(step.date))") : Fmt.monthDay(step.date))
                    .font(AzmFont.body(14, .semibold)).foregroundStyle(step.record ? AzmColor.gold : UF.accent)
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(verbatim: amount.value).font(AzmFont.number(56, .bold)).monospacedDigit().foregroundStyle(UF.ink)
                        .contentTransition(reduced ? .identity : .numericText(value: amount.number))
                    Text(amount.unit).font(AzmFont.body(17, .semibold)).foregroundStyle(UF.muted)
                    if step.load.isHeld {
                        Text(T("· \(Fmt.counted(step.reps, few: "تكرارات", many: "تكرارًا"))", "× \(step.reps)")).font(AzmFont.body(17, .semibold)).foregroundStyle(UF.muted)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .animation(reduced ? nil : .snappy(duration: 0.3), value: amount.number)
                Text(change(lift, index, unit: amount.unit)).font(AzmFont.body(14, .medium)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Button { play(lift) } label: {
                Image(systemName: replay == nil ? "play.fill" : "stop.fill")
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(UF.accent)
                    .frame(width: 48, height: 48)
                    .background(AzmColor.tealSoft, in: Circle())
            }
            .buttonStyle(UFPressStyle(scale: 0.94))
            .accessibilityLabel(replay == nil ? T("شغّل التاريخ من أول حصة", "Play from the first session") : T("إيقاف", "Stop"))
            .accessibilityIdentifier("progress.replay")
        }
    }

    private func change(_ lift: LiftHistory, _ index: Int, unit: String) -> String {
        guard index > 0 else { return T("أول حصة مسجّلة", "First logged session") }
        let gain = lift.gain(at: index)
        guard gain != 0 else { return T("مثل أول حصة", "Same as the first session") }
        let sign = gain > 0 ? "+" : "−"
        return T("\u{2066}\(sign)\(Fmt.kg(abs(gain)))\u{2069} \(unit) منذ أول حصة", "\(sign)\(Fmt.kg(abs(gain))) \(unit) since the first session")
    }

    /// Runs the whole history past in about four seconds, whatever its length.
    private func play(_ lift: LiftHistory) {
        if let running = replay { running.cancel(); replay = nil; return }
        Feedback.play(.rise)
        let last = lift.steps.count - 1
        let stops = min(last, 8)
        let pause = max(0.45, min(0.9, 4.0 / Double(stops + 1)))
        replay = Task {
            for stop in 0...stops {
                at = stop * last / stops
                try? await Task.sleep(for: .seconds(pause))
                if Task.isCancelled { return }
            }
            at = nil
            replay = nil
        }
    }
}

/// The sessions as points on a line; the finger picks the nearest one.
private struct LiftLine: View {
    let lift: LiftHistory
    let selected: Int
    /// The session under the finger, and whether it is still down.
    let pick: (Int, Bool) -> Void

    var body: some View {
        let values = lift.steps.map(lift.value), low = values.min() ?? 0, high = max(values.max() ?? 1, low + 0.001)
        GeometryReader { geo in
            let inset: CGFloat = 10, count = values.count
            let wide = geo.size.width - inset * 2, tall = geo.size.height - inset * 2
            let point = { (i: Int) in
                CGPoint(x: inset + wide * CGFloat(i) / CGFloat(max(1, count - 1)),
                        y: inset + tall * (1 - CGFloat((values[i] - low) / (high - low))))
            }
            let dot = min(9, max(3, wide / CGFloat(count) * 0.5))
            ZStack {
                Path { p in p.addLines(values.indices.map(point)) }
                    .stroke(AzmColor.track, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                Path { p in p.addLines((0...selected).map(point)) }
                    .stroke(AzmColor.teal, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                ForEach(values.indices, id: \.self) { i in
                    Circle().fill(lift.steps[i].record ? AzmColor.gold : i <= selected ? AzmColor.teal : AzmColor.track)
                        .frame(width: dot, height: dot).position(point(i))
                }
                Circle().fill(lift.steps[selected].record ? AzmColor.gold : AzmColor.teal)
                    .frame(width: 18, height: 18)
                    .overlay(Circle().strokeBorder(AzmColor.card, lineWidth: 3))
                    .position(point(selected))
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { g in pick(nearest(g.location.x, inset, wide, count), true) }
                .onEnded { g in pick(nearest(g.location.x, inset, wide, count), false) })
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(T("حصص \(lift.exercise.title)", "\(lift.exercise.title) sessions"))
        .accessibilityValue("\(Fmt.monthDay(lift.steps[selected].date)), \(lift.steps[selected].load.spoken)")
        .accessibilityAdjustableAction { way in
            pick(min(values.count - 1, max(0, selected + (way == .increment ? 1 : -1))), false)
        }
        .accessibilityIdentifier("progress.line")
    }

    private func nearest(_ x: CGFloat, _ inset: CGFloat, _ wide: CGFloat, _ count: Int) -> Int {
        min(count - 1, max(0, Int(((x - inset) / max(1, wide) * CGFloat(count - 1)).rounded())))
    }
}
