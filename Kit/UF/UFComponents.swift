import SwiftUI
import UIKit

// MARK: - Interaction
// `UFPressStyle` lives in Motion/UFMotion.swift with the other motion tokens.

enum UFButtonRole { case primary, secondary, plain, destructive }

struct UFButtonStyle: ButtonStyle {
    var role: UFButtonRole = .primary
    var height: CGFloat = 52
    var expands = true

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(UFFont.body(16, .semibold))
            .lineLimit(1)
            .foregroundStyle(foreground)
            .padding(.horizontal, 20)
            .frame(maxWidth: expands ? .infinity : nil)
            .frame(minHeight: height)
            .background {
                if role != .plain {
                    RoundedRectangle(cornerRadius: UF.Radius.button, style: .continuous)
                        .fill(background)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: UF.Radius.button, style: .continuous))
            .brightness(configuration.isPressed ? -0.05 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(
                configuration.isPressed
                    ? .spring(response: 0.18, dampingFraction: 0.8)
                    : .spring(response: 0.38, dampingFraction: 0.55),
                value: configuration.isPressed
            )
            .animation(UFMotion.smooth, value: isEnabled)
    }

    private var foreground: Color {
        guard isEnabled else { return UF.muted }
        switch role {
        case .primary: return UF.accentInk
        case .secondary: return UF.ink
        case .plain: return UF.accent
        case .destructive: return UF.alert
        }
    }

    private var background: Color {
        guard isEnabled else { return UF.surface }
        switch role {
        case .primary: return UF.accentFill
        case .secondary, .destructive: return UF.surface
        case .plain: return .clear
        }
    }
}

extension ButtonStyle where Self == UFButtonStyle {
    static var ufPrimary: UFButtonStyle { UFButtonStyle(role: .primary) }
    static var ufSecondary: UFButtonStyle { UFButtonStyle(role: .secondary, height: 50) }
    static var ufPlain: UFButtonStyle { UFButtonStyle(role: .plain) }
    static var ufDestructive: UFButtonStyle { UFButtonStyle(role: .destructive, height: 50) }
}

enum UFHaptics {
    static func tick() { UFFeedback.tick() }
    static func selection() { UFFeedback.select() }
    static func success() { UFFeedback.success() }
}

// MARK: - Text

/// Technical label. Latin gets mono + tracking; Arabic keeps El Messiri and
/// takes its character from colour and placement instead.
struct UFLabel: View {
    var text: String
    var size: CGFloat = 11
    var weight: UFFont.LabelWeight = .medium
    var color: Color = UF.muted
    var uppercase = true

    var body: some View {
        Text(uppercase && AppLanguage.current == .en ? text.uppercased() : text)
            .font(UFFont.label(size, weight))
            .tracking(UFFont.tracking(size))
            .foregroundStyle(color)
            .lineLimit(1)
    }
}

struct UFNumber: View {
    var text: String
    var size: CGFloat
    var color: Color = UF.ink
    var mono = false

    var body: some View {
        Text(text)
            .font(mono ? UFFont.mono(size, bold: true) : UFFont.numeral(size))
            .monospacedDigit()
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

struct UFSectionTitle: View {
    var title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(UFFont.display(22))
                .foregroundStyle(UF.ink)
            Spacer(minLength: 8)
            if let trailing {
                UFLabel(text: trailing, size: 10)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Rules

/// Label — leader — value. The ruler is the app's smallest repeating unit.
/// The line is a real sibling, not a stroke behind masked text, so it never
/// leaves a rectangle of background on a washed page.
struct UFRuledRow: View {
    var label: String
    var value: String
    var valueColor: Color = UF.ink
    var strong = false

    var body: some View {
        HStack(spacing: 8) {
            UFLabel(text: label, size: 11, weight: strong ? .semibold : .medium)
            Rectangle()
                .fill(UF.line)
                .frame(height: 0.75)
                .frame(minWidth: 10, maxWidth: .infinity)
            Text(value)
                .font(UFFont.mono(12, bold: strong))
                .monospacedDigit()
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .layoutPriority(1)
        }
        .frame(minHeight: 31)
        .accessibilityElement(children: .combine)
    }
}

/// The first row of a data block is a filled pill, as in the shipped app.
struct UFPillRow: View {
    var label: String
    var value: String
    var background: Color = UF.ink
    var foreground: Color = UF.bg

    var body: some View {
        HStack {
            UFLabel(text: label, size: 11, weight: .semibold, color: foreground)
            Spacer(minLength: 8)
            Text(value)
                .font(UFFont.mono(12, bold: true))
                .monospacedDigit()
                .foregroundStyle(foreground)
        }
        .padding(.horizontal, 16)
        .frame(height: 38)
        .background(Capsule().fill(background))
        .accessibilityElement(children: .combine)
    }
}

struct UFDataBlock<Content: View>: View {
    var pill: (String, String)?
    @ViewBuilder var rows: Content

    var body: some View {
        VStack(spacing: 0) {
            if let pill {
                UFPillRow(label: pill.0, value: pill.1)
                    .padding(.bottom, 6)
            }
            rows
        }
    }
}

// MARK: - Segmented

struct UFSegmented<Value: Hashable>: View {
    var options: [(value: Value, title: String)]
    @Binding var selection: Value

    @Namespace private var thumb
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.tactileChrome) private var chrome
    @Environment(\.tactile) private var palette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    guard !selected else { return }
                    UFHaptics.selection()
                    selection = option.value
                } label: {
                    Text(option.title)
                        .font(UFFont.label(13, selected ? .semibold : .medium))
                        .tracking(UFFont.tracking(12))
                        .foregroundStyle(selected ? (chrome ? palette.onAccent : UF.accentInk) : UF.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(chrome ? AnyShapeStyle(palette.accentCap) : AnyShapeStyle(UF.accentFill))
                                    .matchedGeometryEffect(id: "uf-thumb", in: thumb)
                                    .padding(.horizontal, 2)
                                    .padding(.vertical, 2)
                                    .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(UFPressStyle(scale: 0.94))
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(3)
        .background {
            if chrome {
                Capsule().fill(Color.clear).tactile(.inset, in: Capsule())
            } else {
                Capsule().fill(UF.surface)
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.4, dampingFraction: 0.74), value: selection)
    }
}

/// DAY / WEEK, COUNT / TIME — a knob you can see, exactly like the original.
struct UFKnobToggle: View {
    var options: [String]
    @Binding var index: Int

    @Namespace private var knob
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, title in
                let selected = i == index
                Button {
                    guard !selected else { return }
                    UFHaptics.selection()
                    index = i
                } label: {
                    ZStack {
                        if selected {
                            Capsule()
                                .fill(UF.ink)
                                .matchedGeometryEffect(id: "uf-knob", in: knob)
                                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                        }
                        Text(title)
                            .font(UFFont.label(11, selected ? .semibold : .medium))
                            .tracking(UFFont.tracking(11))
                            .foregroundStyle(selected ? UF.bg : UF.muted)
                            .padding(.horizontal, 16)
                    }
                    .frame(height: 40)
                    .frame(minWidth: 74)
                    .contentShape(Capsule())
                }
                .buttonStyle(UFPressStyle(scale: 0.94))
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(4)
        .background(Capsule().fill(UF.surface))
        .animation(reduceMotion ? .easeOut(duration: 0.2) : UFMotion.bouncy, value: index)
    }
}

// MARK: - Scrubber

struct UFScrubber: View {
    @Binding var value: Double
    var ticks: Int = 28
    var accentTicks: [Int] = []

    @State private var dragging = false
    @State private var lastTick = -1

    var body: some View {
        GeometryReader { geo in
            let knob: CGFloat = 24
            let travel = max(1, geo.size.width - knob)

            let passed = Int((value * Double(ticks - 1)).rounded())

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(UF.surface)
                    .frame(height: 28)

                // The travelled part of the track, a faint wash of accent.
                Capsule()
                    .fill(UF.accentFill.opacity(dragging ? 0.22 : 0.12))
                    .frame(width: knob + CGFloat(value) * travel, height: 28)

                HStack(spacing: 0) {
                    ForEach(0..<ticks, id: \.self) { i in
                        let lit = i <= passed
                        Circle()
                            .fill(accentTicks.contains(i) ? UF.accentFill : (lit ? UF.ink.opacity(0.7) : UF.muted.opacity(0.45)))
                            .frame(width: i % 4 == 0 ? 2.6 : 1.8, height: i % 4 == 0 ? 2.6 : 1.8)
                            .scaleEffect(dragging && i == passed ? 2.2 : 1)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 14)
                .animation(.spring(response: 0.22, dampingFraction: 0.7), value: passed)

                Circle()
                    .fill(UF.ink)
                    .frame(width: knob, height: knob)
                    .overlay(
                        Circle()
                            .fill(UF.accentFill)
                            .frame(width: dragging ? 9 : 6, height: dragging ? 9 : 6)
                    )
                    .shadow(color: .black.opacity(0.22), radius: dragging ? 10 : 4, y: dragging ? 6 : 2)
                    .scaleEffect(dragging ? 1.18 : 1)
                    .offset(x: CGFloat(value) * travel)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: dragging)
            }
            .frame(height: 44)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        dragging = true
                        let raw = (gesture.location.x - knob / 2) / travel
                        value = min(1, max(0, Double(raw)))
                        let tick = Int((value * Double(ticks - 1)).rounded())
                        if tick != lastTick {
                            lastTick = tick
                            let isAccent = accentTicks.contains(tick)
                            KitHaptics.shared.play(.magneticDetent(heavy: isAccent))
                            KitSound.shared.play(.tick, volume: isAccent ? 0.85 : 0.45)
                        }
                    }
                    .onEnded { _ in
                        dragging = false
                        UFHaptics.selection()
                    }
            )
        }
        .frame(height: 44)
        .environment(\.layoutDirection, .leftToRight)
        .animation(dragging ? nil : .spring(response: 0.3, dampingFraction: 0.8), value: value)
        .accessibilityElement()
        .accessibilityValue("\(Int(value * 100))%")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + 0.05)
            case .decrement: value = max(0, value - 0.05)
            @unknown default: break
            }
        }
    }
}

// MARK: - Noise

/// Deterministic speckle, drawn once per size. The original ships a 256 px
/// perlin tile and a normal map; this is the same idea without an asset.
struct UFNoise: View {
    var seed: UInt64 = 7
    var density: Double = 0.16
    var dot: CGFloat = 1.2

    var body: some View {
        Canvas { context, size in
            var state = seed &* 6364136223846793005 &+ 1442695040888963407
            func next() -> Double {
                state = state &* 6364136223846793005 &+ 1442695040888963407
                return Double((state >> 33) & 0x7FFF_FFFF) / Double(0x7FFF_FFFF)
            }
            let count = Int(size.width * size.height * density / 26)
            for _ in 0..<count {
                let x = next() * size.width
                let y = next() * size.height
                let d = dot * (0.5 + next())
                let rect = CGRect(x: x, y: y, width: d, height: d)
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.10 + next() * 0.28)))
            }
        }
        .allowsHitTesting(false)
        .drawingGroup()
    }
}

// MARK: - Slab

/// The cut of ground the exploded views stand on: a light surface face, a thin
/// accent horizon, and a black speckled cross-section with a jagged underside.
/// The cross-section is always black — in the shipped app the earth does not
/// change colour when the skin does.
struct UFSlabShape: Shape {
    var surfaceFraction: CGFloat = 0.34
    var bodyFraction: CGFloat = 0.80
    var spikes: Int = 7

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let top = rect.height * surfaceFraction
        let bottom = rect.height * bodyFraction
        p.move(to: CGPoint(x: 0, y: top))
        p.addLine(to: CGPoint(x: rect.width, y: top))
        p.addLine(to: CGPoint(x: rect.width, y: bottom))
        for i in stride(from: spikes, through: 1, by: -1) {
            let t = CGFloat(i) / CGFloat(spikes)
            let x = rect.width * t
            let jag = (i % 2 == 0) ? 0.13 : 0.05
            p.addLine(to: CGPoint(x: x, y: rect.height - rect.height * jag))
        }
        p.addLine(to: CGPoint(x: 0, y: bottom))
        p.closeSubpath()
        return p
    }
}

struct UFSlab<Content: View>: View {
    var height: CGFloat = 200
    var surface: Color = UF.surface
    var surfaceFraction: CGFloat = 0.34
    @ViewBuilder var content: Content

    private var horizon: CGFloat { height * surfaceFraction }
    private let earth = Color(hex: 0x08090B)

    var body: some View {
        ZStack(alignment: .top) {
            UFSlabShape(surfaceFraction: surfaceFraction)
                .fill(earth)
                .overlay(
                    UFNoise(seed: 31, density: 0.42, dot: 1.0)
                        .opacity(0.55)
                        .clipShape(UFSlabShape(surfaceFraction: surfaceFraction))
                )

            UnevenRoundedRectangle(
                topLeadingRadius: 12,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 12,
                style: .continuous
            )
            .fill(surface)
            .frame(height: horizon)

            Rectangle()
                .fill(UF.accentFill)
                .frame(height: 2)
                .offset(y: horizon - 1)

            content
                .frame(height: horizon, alignment: .bottom)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Thumbnail

/// A bundled photo under UFUQ's slate: grain, top and bottom scrims, a mono code
/// and an optional badge. Falls back to a procedural horizon when the image is missing.
struct UFThumb: View {
    var name: String
    var code: String? = nil
    var badge: String? = nil
    var corner: CGFloat = 10
    var labelSize: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let photo = Pictures.ui(name) {
                    Image(uiImage: photo).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height).clipped()
                } else {
                    LinearGradient(colors: [UF.blue.opacity(0.6), UF.bg], startPoint: .top, endPoint: .bottom)
                    Rectangle().fill(UF.accentFill).frame(height: 1.5).offset(y: geo.size.height * 0.12)
                }
                UFNoise(seed: 11, density: 0.1, dot: 0.9).opacity(0.5)
                LinearGradient(colors: [.black.opacity(0.35), .clear, .clear, .black.opacity(0.55)],
                               startPoint: .top, endPoint: .bottom)
                VStack {
                    HStack {
                        if let code {
                            Text(verbatim: code).font(UFFont.mono(labelSize, bold: true)).foregroundStyle(.white)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        Spacer()
                    }
                    Spacer()
                    HStack {
                        Spacer()
                        if let badge {
                            Text(verbatim: badge).font(UFFont.mono(labelSize + 1, bold: true))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(.black.opacity(0.45), in: Capsule())
                        }
                    }
                }
                .padding(labelSize)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
    }
}

// MARK: - Chart

/// A vector of samples SwiftUI can interpolate, so one data set morphs into
/// another point by point instead of cutting.
struct UFSamples: VectorArithmetic {
    var values: [Double]

    static var zero: UFSamples { UFSamples(values: []) }

    static func + (lhs: UFSamples, rhs: UFSamples) -> UFSamples {
        let n = max(lhs.values.count, rhs.values.count)
        return UFSamples(values: (0..<n).map { i in
            (i < lhs.values.count ? lhs.values[i] : 0) + (i < rhs.values.count ? rhs.values[i] : 0)
        })
    }

    static func - (lhs: UFSamples, rhs: UFSamples) -> UFSamples {
        let n = max(lhs.values.count, rhs.values.count)
        return UFSamples(values: (0..<n).map { i in
            (i < lhs.values.count ? lhs.values[i] : 0) - (i < rhs.values.count ? rhs.values[i] : 0)
        })
    }

    mutating func scale(by rhs: Double) {
        values = values.map { $0 * rhs }
    }

    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }
}

/// Normalised samples (0…1) drawn as a smooth curve, open or closed to the
/// baseline. Animatable, so changing the data set morphs the line.
struct UFChartCurve: Shape {
    var samples: UFSamples
    var closed = false

    var animatableData: UFSamples {
        get { samples }
        set { samples = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let values = samples.values
        var path = Path()
        guard values.count > 1 else { return path }
        let points = values.enumerated().map { i, v in
            CGPoint(
                x: rect.width * CGFloat(i) / CGFloat(values.count - 1),
                y: rect.height * (1 - CGFloat(v) * 0.86) - 4
            )
        }
        path.move(to: points[0])
        for i in 1..<points.count {
            let prev = points[i - 1]
            let cur = points[i]
            let mid = CGPoint(x: (prev.x + cur.x) / 2, y: (prev.y + cur.y) / 2)
            path.addQuadCurve(to: mid, control: prev)
            if i == points.count - 1 { path.addLine(to: cur) }
        }
        if closed, let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: rect.height))
            path.addLine(to: CGPoint(x: points[0].x, y: rect.height))
            path.closeSubpath()
        }
        return path
    }
}

struct UFChart: View {
    var values: [Double]
    var height: CGFloat = 92
    var tint: Color = UF.accentFill
    var marker: Double = 0.5
    var showsMarker = true
    /// When set, a value bubble rides above the marker.
    var unit: String? = nil
    /// Draws the line in from the left the first time it appears.
    var drawn = true

    private var normalized: [Double] {
        guard let lo = values.min(), let hi = values.max() else { return [] }
        let span = max(0.001, hi - lo)
        return values.map { ($0 - lo) / span }
    }

    var body: some View {
        GeometryReader { geo in
            let samples = UFSamples(values: normalized)
            let y = markerY(in: geo.size)
            let x = geo.size.width * CGFloat(marker)

            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(UF.line)
                    .frame(height: 0.75)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                UFChartCurve(samples: samples, closed: true)
                    .fill(
                        LinearGradient(colors: [tint.opacity(0.5), tint.opacity(0.03)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: drawn ? geo.size.width : 0)
                    }

                UFChartCurve(samples: samples)
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

                if showsMarker {
                    Rectangle()
                        .fill(UF.ink.opacity(0.5))
                        .frame(width: 0.75, height: geo.size.height)
                        .offset(x: x)

                    Circle()
                        .fill(UF.bg)
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(tint, lineWidth: 2))
                        .shadow(color: tint.opacity(0.6), radius: 5)
                        .position(x: x, y: y)

                    if let unit {
                        let value = interpolatedValue
                        Text(verbatim: "\(String(format: "%.1f", value)) \(unit)")
                            .font(UFFont.mono(9, bold: true))
                            .monospacedDigit()
                            .contentTransition(.numericText(value: value))
                            .foregroundStyle(UF.bg)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(Capsule().fill(UF.ink))
                            .fixedSize()
                            .position(
                                x: min(max(x, 34), geo.size.width - 34),
                                y: max(10, y - 20)
                            )
                            .animation(.snappy(duration: 0.2), value: value)
                    }
                }
            }
            .opacity(drawn ? 1 : 0.0001)
        }
        .frame(height: height)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private var interpolatedValue: Double {
        guard values.count > 1 else { return values.first ?? 0 }
        let t = marker * Double(values.count - 1)
        let i = min(values.count - 2, max(0, Int(t)))
        let f = t - Double(i)
        return values[i] + (values[i + 1] - values[i]) * f
    }

    private func markerY(in size: CGSize) -> CGFloat {
        let n = normalized
        guard n.count > 1 else { return size.height / 2 }
        let t = marker * Double(n.count - 1)
        let i = min(n.count - 2, max(0, Int(t)))
        let f = t - Double(i)
        let v = n[i] + (n[i + 1] - n[i]) * f
        return size.height * (1 - CGFloat(v) * 0.86) - 4
    }
}

// MARK: - Misc

struct UFChip: View {
    var title: String
    var selected = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Circle()
                    .fill(selected ? UF.accentInk : UF.muted.opacity(0.6))
                    .frame(width: 5, height: 5)
                    .scaleEffect(selected ? 1.25 : 1)
                Text(title)
                    .font(UFFont.label(10, .semibold))
                    .tracking(UFFont.tracking(11))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(selected ? UF.accentInk : UF.ink)
            }
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(Capsule().fill(selected ? UF.accentFill : UF.surface))
            .overlay(Capsule().stroke(selected ? .clear : UF.line, lineWidth: 1))
            .shadow(color: selected ? UF.accentFill.opacity(0.35) : .clear, radius: 8, y: 3)
        }
        .buttonStyle(UFPressStyle(scale: 0.92))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

struct UFStepper: View {
    @Binding var value: Int
    var range: ClosedRange<Int>

    @State private var bumpMinus = 0
    @State private var bumpPlus = 0

    var body: some View {
        HStack(spacing: 0) {
            stepButton("minus", enabled: value > range.lowerBound, bump: bumpMinus) {
                bumpMinus += 1
                value = max(range.lowerBound, value - 1)
            }
            Text(verbatim: String(value))
                .font(UFFont.numeral(34))
                .monospacedDigit()
                .foregroundStyle(UF.ink)
                .frame(minWidth: 64)
                .contentTransition(.numericText(value: Double(value)))
            stepButton("plus", enabled: value < range.upperBound, bump: bumpPlus) {
                bumpPlus += 1
                value = min(range.upperBound, value + 1)
            }
        }
        .frame(height: 58)
        .background(Capsule().fill(UF.surface))
        .accessibilityElement(children: .ignore)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + 1)
            case .decrement: value = max(range.lowerBound, value - 1)
            @unknown default: break
            }
        }
    }

    private func stepButton(_ symbol: String, enabled: Bool, bump: Int, action: @escaping () -> Void) -> some View {
        Button {
            UFHaptics.tick()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.7)) { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(enabled ? UF.ink : UF.muted.opacity(0.4))
                .symbolEffect(.bounce.byLayer, value: bump)
                .frame(width: 56, height: 58)
                .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.86))
        .buttonRepeatBehavior(.enabled)
        .disabled(!enabled)
    }
}

struct UFCloseButton: View {
    var onDark = false
    var action: () -> Void

    var body: some View {
        Button {
            UFFeedback.tap()
            action()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(onDark ? .white.opacity(0.9) : UF.ink)
                .frame(width: 38, height: 38)
                .background(Circle().fill(onDark ? Color.white.opacity(0.12) : UF.surface))
                .frame(width: UF.minTouch, height: UF.minTouch)
                .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.86))
        .accessibilityLabel(L.t("إغلاق", "Close"))
    }
}

struct UFIconButton: View {
    var symbol: String
    var label: String
    var action: () -> Void

    @State private var taps = 0

    var body: some View {
        Button {
            taps += 1
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(UF.ink)
                .symbolEffect(.bounce, value: taps)
                .frame(width: 40, height: 40)
                .background(Circle().fill(UF.surface))
                .frame(width: UF.minTouch, height: UF.minTouch)
                .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .accessibilityLabel(label)
    }
}

/// Three words and one gold dot. The dot travels between tabs and stretches
/// in flight, the way a drop of liquid would.
struct UFDock<Tab: Hashable>: View {
    @Binding var tab: Tab
    var tabs: [Tab]
    var title: (Tab) -> String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var index: Int { tabs.firstIndex(of: tab) ?? 0 }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { item in
                let selected = tab == item
                Button {
                    guard item != tab else { return }
                    UFHaptics.selection()
                    tab = item
                } label: {
                    Text(title(item))
                        .font(UFFont.label(10, selected ? .semibold : .medium))
                        .tracking(UFFont.tracking(10))
                        .foregroundStyle(selected ? UF.ink : UF.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .scaleEffect(selected ? 1.06 : 1)
                        .offset(y: selected ? -2 : 0)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .contentShape(Rectangle())
                }
                .buttonStyle(UFPressStyle(scale: 0.9))
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .overlay {
            GeometryReader { geo in
                let slot = geo.size.width / CGFloat(tabs.count)
                let reduceMotion = self.reduceMotion
                Capsule()
                    .fill(UF.accentFill)
                    .keyframeAnimator(initialValue: CGFloat(5), trigger: tab) { view, width in
                        view.frame(width: reduceMotion ? 5 : width, height: 5)
                    } keyframes: { _ in
                        KeyframeTrack {
                            CubicKeyframe(26, duration: 0.14)
                            SpringKeyframe(5, duration: 0.42, spring: .bouncy)
                        }
                    }
                    .shadow(color: UF.accentFill.opacity(0.7), radius: 4)
                    .position(x: slot * (CGFloat(index) + 0.5), y: geo.size.height - 9)
            }
            .allowsHitTesting(false)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.78), value: tab)
        .padding(.horizontal, 12)
        .background(
            UF.bg
                .overlay(alignment: .top) {
                    Rectangle().fill(UF.line).frame(height: 0.75)
                }
        )
    }
}

// MARK: - Ground

/// A quiet wash instead of a flat fill: a soft radial lift at the top and a
/// trace of grain. It never sits on a surface, only behind one.
struct UFBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            UF.bg
            RadialGradient(
                colors: [UF.ink.opacity(scheme == .dark ? 0.055 : 0.035), .clear],
                center: .init(x: 0.5, y: 0.08),
                startRadius: 10,
                endRadius: 460
            )
            UFNoise(seed: 99, density: 0.05, dot: 0.8)
                .opacity(scheme == .dark ? 0.32 : 0.22)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Switch

/// A switch in the house material: gold track when on, ink knob, no system
/// tint to fight. The knob stretches under the finger, then springs across.
struct UFSwitch: View {
    @Binding var isOn: Bool
    var label: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : UFMotion.bouncy) { isOn.toggle() }
            UFFeedback.select()
        } label: {
            Color.clear.frame(width: 54, height: 32)
        }
        .buttonStyle(UFSwitchStyle(isOn: isOn))
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? L.t("مفعّل", "On") : L.t("متوقف", "Off"))
        .accessibilityAddTraits(.isToggle)
    }
}

private struct UFSwitchStyle: ButtonStyle {
    var isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? UF.accentFill : UF.surface)
                .overlay(Capsule().stroke(isOn ? .clear : UF.line, lineWidth: 1))
            Capsule()
                .fill(isOn ? UF.accentInk : UF.ink)
                .frame(width: pressed ? 33 : 26, height: 26)
                .padding(3)
                .shadow(color: .black.opacity(0.2), radius: pressed ? 4 : 2, y: 1)
        }
        .frame(width: 54, height: 32)
        .contentShape(Rectangle())
        .overlay { configuration.label.allowsHitTesting(false) }
        .animation(.spring(response: 0.26, dampingFraction: 0.72), value: pressed)
    }
}
