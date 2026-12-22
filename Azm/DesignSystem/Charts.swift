import SwiftUI

/// Weekly bars from the reference: thin soft capsules, today in teal with its day letter
/// set in a teal disc. Time runs left to right in both languages (house rule for charts).
struct WeekBars: View {
    var values: [Double]          // 0…1 per day, oldest first
    var labels: [String]
    var highlight: Int
    /// Days that count (trained); they wear a soft teal, the highlighted day full teal.
    var active: Set<Int> = []
    var tint: Color = AzmColor.teal
    var height: CGFloat = 76

    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(values.indices, id: \.self) { i in
                VStack(spacing: 8) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(AzmColor.track.opacity(0.7)).frame(width: 9)
                        Capsule()
                            .fill(i == highlight ? AnyShapeStyle(LinearGradient(colors: [tint.opacity(0.75), tint], startPoint: .top, endPoint: .bottom))
                                  : active.contains(i) ? AnyShapeStyle(tint.opacity(0.38))
                                  : AnyShapeStyle(UF.muted.opacity(0.18)))
                            .frame(width: 9, height: max(9, height * (shown ? values[i] : 0.06)))
                            .shadow(color: i == highlight ? tint.opacity(0.4) : .clear, radius: 5, y: 3)
                    }
                    .frame(height: height)
                    ZStack {
                        if i == highlight { Circle().fill(tint).frame(width: 22, height: 22) }
                        Text(labels[i])
                            .font(AzmFont.body(10, i == highlight ? .bold : .medium))
                            .foregroundStyle(i == highlight ? AzmColor.onAccent : UF.muted)
                    }
                    .frame(height: 22)
                }
                .frame(maxWidth: .infinity)
                .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.75).delay(0.2 + Double(i) * 0.05), value: shown)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear { shown = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("نشاط الأسبوع", "Weekly activity"))
    }
}

/// A smooth area chart with a scrubber. Dragging moves a bead along the curve with a tick
/// of sound per day; letting go settles on the nearest point. Left to right always.
struct TrendChart: View {
    var values: [Double]
    var labels: [String]
    var tint: Color = AzmColor.coral
    var format: (Double) -> String = { num($0) }
    @Binding var selected: Int

    @State private var drawn = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let pts = points(in: geo.size)
                ZStack(alignment: .topLeading) {
                    // grid
                    ForEach(0..<3) { i in
                        Rectangle().fill(UF.line.opacity(0.6)).frame(height: 0.75)
                            .offset(y: geo.size.height * CGFloat(i + 1) / 4)
                    }
                    area(pts, height: geo.size.height)
                        .fill(LinearGradient(colors: [tint.opacity(0.28), tint.opacity(0)], startPoint: .top, endPoint: .bottom))
                        .mask(alignment: .leading) { Rectangle().frame(width: geo.size.width * drawn) }
                    curve(pts)
                        .trim(from: 0, to: drawn)
                        .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .shadow(color: tint.opacity(0.35), radius: 4, y: 3)
                    if pts.indices.contains(selected) {
                        let p = pts[selected]
                        Rectangle()
                            .fill(LinearGradient(colors: [tint.opacity(0.0), tint.opacity(0.45)], startPoint: .bottom, endPoint: .top))
                            .frame(width: 1.5, height: geo.size.height - p.y)
                            .position(x: p.x, y: p.y + (geo.size.height - p.y) / 2)
                        Circle().fill(.white).frame(width: 14, height: 14)
                            .overlay(Circle().stroke(tint, lineWidth: 3))
                            .shadow(color: tint.opacity(0.5), radius: 6)
                            .position(p)
                        Text(verbatim: format(values[selected]))
                            .font(AzmFont.number(11, .semibold))
                            .foregroundStyle(AzmColor.card)  // inverts with the ink badge in dark mode
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Capsule().fill(UF.ink))
                            .fixedSize()
                            .position(x: min(max(p.x, 26), geo.size.width - 26), y: max(p.y - 24, 10))
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                    let step = geo.size.width / CGFloat(max(1, values.count - 1))
                    let i = min(values.count - 1, max(0, Int((g.location.x / step).rounded())))
                    if i != selected { Feedback.play(.tick); selected = i }
                })
            }
            HStack(spacing: 0) {
                ForEach(labels.indices, id: \.self) { i in
                    Text(labels[i])
                        .font(AzmFont.body(10, i == selected ? .bold : .regular))
                        .foregroundStyle(i == selected ? UF.ink : UF.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, -8)
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear {
            if reduceMotion { drawn = 1 } else { withAnimation(.easeOut(duration: 1.1).delay(0.2)) { drawn = 1 } }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(labels.indices.contains(selected) ? labels[selected] : "")
        .accessibilityValue(values.indices.contains(selected) ? format(values[selected]) : "")
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: selected = min(values.count - 1, selected + 1)
            case .decrement: selected = max(0, selected - 1)
            default: break
            }
        }
    }

    private func points(in size: CGSize) -> [CGPoint] {
        guard values.count > 1 else { return [] }
        let lo = (values.min() ?? 0) * 0.85, hi = max((values.max() ?? 1) * 1.08, lo + 1)
        let step = size.width / CGFloat(values.count - 1)
        return values.enumerated().map { i, v in
            CGPoint(x: CGFloat(i) * step, y: size.height * (1 - CGFloat((v - lo) / (hi - lo))))
        }
    }

    private func curve(_ pts: [CGPoint]) -> Path {
        Path { p in
            guard let first = pts.first else { return }
            p.move(to: first)
            for i in 1..<pts.count {
                let a = pts[i - 1], b = pts[i]
                let mid = (b.x - a.x) / 2
                p.addCurve(to: b, control1: CGPoint(x: a.x + mid, y: a.y), control2: CGPoint(x: b.x - mid, y: b.y))
            }
        }
    }

    private func area(_ pts: [CGPoint], height: CGFloat) -> Path {
        var p = curve(pts)
        guard let first = pts.first, let last = pts.last else { return p }
        p.addLine(to: CGPoint(x: last.x, y: height))
        p.addLine(to: CGPoint(x: first.x, y: height))
        p.closeSubpath()
        return p
    }
}

/// Small rising bars, the step count's sparkline from the reference, last bar in tint.
struct MiniBars: View {
    var values: [Double]
    var tint: Color = AzmColor.teal
    var accent: Color = AzmColor.coral
    var height: CGFloat = 40

    var body: some View {
        let hi = max(values.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(values.indices, id: \.self) { i in
                Capsule()
                    .fill(i == values.count - 1 ? accent : tint.opacity(0.35 + 0.5 * values[i] / hi))
                    .frame(width: 6, height: max(6, height * values[i] / hi))
            }
        }
        .frame(height: height, alignment: .bottom)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// Daily bars with a value bubble over the selected day; a tap or drag selects. Rest days stay
/// as a low stub, so a zero reads as a zero instead of a dip in a curve.
struct DayBars: View {
    var values: [Double]
    var labels: [String]
    var tint: Color = AzmColor.teal
    var format: (Double) -> String
    @Binding var selected: Int

    @State private var grown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let hi = max(values.max() ?? 1, 1)
        VStack(spacing: 10) {
            GeometryReader { geo in
                let slot = geo.size.width / CGFloat(max(1, values.count))
                ZStack(alignment: .bottomLeading) {
                    ForEach(values.indices, id: \.self) { i in
                        let h = max(8, (geo.size.height - 30) * CGFloat(values[i] / hi))
                        Capsule()
                            .fill(i == selected ? AnyShapeStyle(LinearGradient(colors: [tint.opacity(0.8), tint], startPoint: .top, endPoint: .bottom))
                                                : AnyShapeStyle(values[i] > 0 ? tint.opacity(0.3) : AzmColor.track))
                            .frame(width: min(26, slot * 0.5), height: grown ? h : 8)
                            .position(x: slot * (CGFloat(i) + 0.5), y: geo.size.height - (grown ? h : 8) / 2)
                            .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.78).delay(Double(i) * 0.04), value: grown)
                        if i == selected {
                            Text(verbatim: format(values[i]))
                                .font(AzmFont.number(11, .semibold)).foregroundStyle(AzmColor.card)  // inverts with the ink badge in dark mode
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Capsule().fill(UF.ink))
                                .fixedSize()
                                .position(x: min(max(slot * (CGFloat(i) + 0.5), 28), geo.size.width - 28), y: geo.size.height - h - 18)
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                    let i = min(values.count - 1, max(0, Int(g.location.x / slot)))
                    if i != selected { Feedback.play(.tick); selected = i }
                })
            }
            HStack(spacing: 0) {
                ForEach(labels.indices, id: \.self) { i in
                    Text(labels[i])
                        .font(AzmFont.body(10, i == selected ? .bold : .regular))
                        .foregroundStyle(i == selected ? UF.ink : UF.muted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onAppear { grown = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(labels.indices.contains(selected) ? labels[selected] : "")
        .accessibilityValue(values.indices.contains(selected) ? format(values[selected]) : "")
        .accessibilityAdjustableAction { dir in
            if dir == .increment { selected = min(values.count - 1, selected + 1) }
            if dir == .decrement { selected = max(0, selected - 1) }
        }
    }
}
