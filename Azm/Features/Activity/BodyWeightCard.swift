import SwiftUI

/// Body weight against the goal line, with the weekly rate (openGym's body-weight chart).
struct BodyWeightCard: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        let entries = Array(store.bodyWeights.suffix(9))
        let rate: Double = {
            guard let f = entries.first, let l = entries.last, l.date > f.date else { return 0 }
            let weeks = l.date.timeIntervalSince(f.date) / (7 * 86400)
            return weeks > 0 ? (l.kg - f.kg) / weeks : 0
        }()
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("وزن الجسم", "Body weight")).font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
                    if entries.count >= 2 {
                        Text(T("\(num(abs(rate), 2)) كجم \(rate <= 0 ? "أقل" : "أكثر") كل أسبوع", "\(num(abs(rate), 2)) kg \(rate <= 0 ? "down" : "up") per week"))
                            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    }
                }
                Spacer()
                Button {
                    Feedback.play(.open)
                    router.showWeigh = true
                } label: {
                    Label(T("سجّل", "Log"), systemImage: "plus")
                        .font(AzmFont.body(13, .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 14).frame(height: 36)
                        .background(Capsule().fill(Color(hex: 0x7B6AD8)))
                        .frame(minHeight: 44)
                }
                .buttonStyle(UFPressStyle(scale: 0.94))
            }
            if let last = entries.last {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: num(last.kg, 1)).font(AzmFont.number(28, .semibold)).foregroundStyle(UF.ink)
                    Text(T("كجم", "kg")).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    Spacer()
                    Text(T("الهدف \(num(store.goalWeight, 1))", "Goal \(num(store.goalWeight, 1))"))
                        .font(AzmFont.body(12, .medium)).foregroundStyle(AzmColor.lilac)
                }
                WeightChart(values: entries.map(\.kg), goal: store.goalWeight)
                    .frame(height: 90)
            } else {
                Text(T("سجّل وزنك أول مرة لترى خطّه هنا.", "Log your weight once to start the line."))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
        }
        .softCard(padding: 18)
    }
}

private struct WeightChart: View {
    var values: [Double]
    var goal: Double

    var body: some View {
        GeometryReader { geo in
            let lo = min(values.min() ?? goal, goal) - 0.6, hi = max(values.max() ?? goal, goal) + 0.6
            let y: (Double) -> CGFloat = { geo.size.height * (1 - CGFloat(($0 - lo) / (hi - lo))) }
            let pts = values.enumerated().map { i, v in
                CGPoint(x: geo.size.width * CGFloat(i) / CGFloat(max(1, values.count - 1)), y: y(v))
            }
            ZStack {
                Path { p in p.move(to: CGPoint(x: 0, y: y(goal))); p.addLine(to: CGPoint(x: geo.size.width, y: y(goal))) }
                    .stroke(AzmColor.lilac.opacity(0.7), style: StrokeStyle(lineWidth: 1.25, dash: [4, 4]))
                Path { p in
                    for (i, pt) in pts.enumerated() { i == 0 ? p.move(to: pt) : p.addLine(to: pt) }
                }
                .stroke(AzmColor.lilac, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                ForEach(pts.indices, id: \.self) { i in
                    Circle().fill(i == pts.count - 1 ? AzmColor.lilac : AzmColor.card)
                        .frame(width: i == pts.count - 1 ? 10 : 6, height: i == pts.count - 1 ? 10 : 6)
                        .overlay(Circle().stroke(AzmColor.lilac, lineWidth: 1.5))
                        .position(pts[i])
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// Log today's weight by typing it or adjusting it in 0.1 kg steps.
struct WeighSheet: View {
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var weightText = ""
    @State private var selection: TextSelection?
    @FocusState private var editing: Bool

    private static let minimumWeight = 30.0

    private var weight: Double? {
        let normalized = weightText.trimmingCharacters(in: .whitespacesAndNewlines).map { character -> String in
            if character == "," || character == "٫" { return "." }
            if let digit = character.wholeNumberValue, (0...9).contains(digit) { return String(digit) }
            return String(character)
        }.joined()
        guard normalized.allSatisfy({ "0123456789.".contains($0) }),
              let kg = Double(normalized), (kg * 10).isFinite else { return nil }
        return (kg * 10).rounded() / 10
    }

    private var canSave: Bool { (weight ?? 0) >= Self.minimumWeight }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Text(T("وزن اليوم", "Today's weight")).font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                    .padding(.top, 18)
                HStack(spacing: 12) {
                    step("minus", -0.1)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        TextField(T("الوزن", "Weight"), text: $weightText, selection: $selection)
                            .font(AzmFont.number(42, .semibold)).foregroundStyle(UF.ink)
                            .monospacedDigit()
                            .multilineTextAlignment(.center)
                            .keyboardType(.decimalPad)
                            .focused($editing)
                            .onChange(of: editing) { _, focused in
                                if focused {
                                    selection = TextSelection(range: weightText.startIndex..<weightText.endIndex)
                                }
                            }
                            .padding(.vertical, 6)
                            .background {
                                RoundedRectangle(cornerRadius: 14).fill(AzmColor.card)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(editing ? UF.accent : UF.line, lineWidth: 1)
                            }
                            .accessibilityLabel(T("الوزن بالكيلوغرام", "Weight in kilograms"))
                        Text(T("كجم", "kg")).font(AzmFont.body(15)).foregroundStyle(UF.muted)
                    }
                    step("plus", 0.1)
                }
                .environment(\.layoutDirection, .leftToRight)
                Text(canSave || weightText.isEmpty
                     ? T("يُحفظ في سجلك على هذا الجهاز فقط.", "Kept in your log on this device only.")
                     : T("أدخل وزنًا صالحًا لا يقل عن 30 كجم.", "Enter a valid weight of at least 30 kg."))
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
            }
            .padding(AzmMetric.gutter)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                guard let weight, canSave else { return }
                store.logWeight(weight)
                UFToastCenter.shared.show(T("سُجّل وزنك", "Weight logged"), symbol: "scalemass.fill")
                dismiss()
            } label: { Text(T("سجّل الوزن", "Log weight")) }
            .buttonStyle(AzmButtonStyle(tone: .teal))
            .disabled(!canSave)
            .opacity(canSave ? 1 : 0.5)
            .padding(AzmMetric.gutter)
        }
        .background(AzmBackground(tone: .cool))
        .onAppear { weightText = weightString(store.bodyWeight) }
    }

    private func weightString(_ kg: Double) -> String {
        kg.formatted(.number.locale(Locale(identifier: "en_US")).grouping(.never).precision(.fractionLength(1)))
    }

    private func step(_ symbol: String, _ delta: Double) -> some View {
        Button {
            Feedback.play(.tick)
            let updated = max(Self.minimumWeight, (weight ?? store.bodyWeight) + delta)
            weightText = weightString(updated)
        } label: {
            Image(systemName: symbol).font(.system(size: 18, weight: .bold)).foregroundStyle(UF.ink)
                .frame(width: 56, height: 56)
                .background(Circle().fill(AzmColor.card))
                .shadow(color: AzmColor.shadow.opacity(0.1), radius: 8, y: 4)
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(delta > 0 ? T("زِد", "Increase") : T("أنقص", "Decrease"))
    }
}
