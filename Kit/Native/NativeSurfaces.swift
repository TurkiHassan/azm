import Orb
import Pow
import SwiftUI

// MARK: Ambient field

/// A softly animated 3 × 3 light field with optional grain.
struct AmbientField: View {
    var colors: [Color]
    var animate = true
    var grain: Double = 0.06
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.scenePhase) private var scenePhase

    private var isAnimating: Bool { animate && !reduce && scenePhase == .active }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: !isAnimating)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let s = Float(sin(t * 0.35)) * 0.07, c = Float(cos(t * 0.27)) * 0.08
            MeshGradient(width: 3, height: 3, points: [
                [0, 0], [0.5 + s, 0], [1, 0],
                [0, 0.5 + c], [0.5 - c, 0.5 + s], [1, 0.5 - s],
                [0, 1], [0.5 + c, 1], [1, 1],
            ], colors: Array((colors + colors + colors).prefix(9)), smoothsColors: true)
        }
        .overlay { if grain > 0 { UFNoise(seed: 5, density: 0.22, dot: 0.8).opacity(grain * 6).blendMode(.overlay) } }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: Photo card

/// A deep full-bleed photo card (Travel): title with an italic/display accent,
/// readable photo metadata and a separate favourite action.
struct PhotoCard: View {
    var image: String
    var title: String
    var accent: String? = nil
    var accentFont: Font? = nil
    var tags: [String] = []
    var price: String? = nil
    var unit: String? = nil
    var cta: String? = nil
    var height: CGFloat = 400
    var stacked = true
    @Binding var liked: Bool
    var action: () -> Void = {}

    @State private var sheenCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        Button {
            sheenCount += 1
            Feedback.play(.open)
            action()
        } label: {
            artwork
        }
        .buttonStyle(UFPressStyle(scale: 0.978))
        .accessibilityElement(children: .combine)
        .overlay(alignment: .topTrailing) {
            favouriteButton
        }
        .background(alignment: .top) {
            if stacked {
                ZStack {
                    RoundedRectangle(cornerRadius: Native.radius)
                        .fill(UF.surface.opacity(0.45))
                        .padding(.horizontal, 42)
                        .offset(y: -22)
                    RoundedRectangle(cornerRadius: Native.radius)
                        .fill(UF.surface.opacity(0.75))
                        .padding(.horizontal, 20)
                        .offset(y: -11)
                }
                .frame(height: height)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .shadow(color: .black.opacity(0.22), radius: 20, y: 11)
    }

    private var artwork: some View {
        ZStack(alignment: .bottomLeading) {
            GeometryReader { geometry in
                Picture(name: image)
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
            }
            .frame(height: height)
            .accessibilityHidden(true)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.08), location: 0),
                    .init(color: .clear, location: 0.30),
                    .init(color: .black.opacity(0.56), location: 0.63),
                    .init(color: .black.opacity(0.89), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 10) {
                (Text(title + " ").font(UFFont.body(24, .medium)) +
                 (accent.map { Text($0).font(accentFont ?? UFFont.display(26)) } ?? Text("")))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                if !tags.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(tags, id: \.self) { tag in
                            Text(tag)
                                .font(UFFont.body(11, .medium))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .background(.white.opacity(0.16), in: Capsule())
                                .overlay(Capsule().strokeBorder(.white.opacity(0.24), lineWidth: 0.75))
                        }
                    }
                }

                HStack(alignment: .lastTextBaseline) {
                    if let price {
                        HStack(alignment: .lastTextBaseline, spacing: 4) {
                            Text(verbatim: price)
                                .font(UFFont.numeral(26))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            if let unit {
                                Text(unit)
                                    .font(UFFont.body(13))
                                    .foregroundStyle(.white.opacity(0.78))
                                    .lineLimit(1)
                            }
                        }
                        .environment(\.layoutDirection, .leftToRight)
                    }
                    Spacer(minLength: 8)
                    if let cta {
                        Text(cta)
                            .font(UFFont.body(14, .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 18)
                            .frame(height: 44)
                            .background(.white.opacity(0.17), in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(0.36), lineWidth: 1))
                    }
                }
            }
            .padding(20)
        }
        .specularSweep(trigger: sheenCount, strength: 0.24)
        .clipShape(RoundedRectangle(cornerRadius: Native.radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Native.radius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.28), .clear, .white.opacity(0.12)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
                .allowsHitTesting(false)
        )
        .contentShape(RoundedRectangle(cornerRadius: Native.radius, style: .continuous))
    }

    private var favouriteButton: some View {
        Button {
            Feedback.play(liked ? .close : .confirm)
            withAnimation(reduce ? nil : StudioPhysics.tactile) { liked.toggle() }
        } label: {
            Image(systemName: liked ? "heart.fill" : "heart")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(liked ? Color(hex: 0xAB2334) : .black)
                .frame(width: 46, height: 46)
                .background(.white, in: Circle())
                .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
                .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.90))
        .padding(14)
        .accessibilityLabel(liked
            ? T("إزالة من المفضّلة", "Remove from favourites")
            : T("إضافة إلى المفضّلة", "Add to favourites"))
        .accessibilityAddTraits(liked ? .isSelected : [])
    }
}

// MARK: Task sheets

/// A scrollable task sheet that follows the system keyboard and dismissal gestures.
struct NotchSheet<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    var fill: Color
    @ViewBuilder var sheet: () -> SheetContent

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            VStack(alignment: .trailing, spacing: 0) {
                CircleIconButton(
                    symbol: "xmark",
                    label: T("إغلاق", "Close"),
                    style: .light
                ) {
                    isPresented = false
                }
                .padding(.horizontal, Native.gutter)
                .padding(.top, 10)
                .accessibilityIdentifier("sheet.close")

                ScrollView {
                    sheet()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Native.gutter)
                        .padding(.top, 4)
                        .padding(.bottom, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(34)
            .presentationBackground(fill)
        }
    }
}

extension View {
    func notchSheet<C: View>(isPresented: Binding<Bool>, fill: Color = UF.surface, @ViewBuilder content: @escaping () -> C) -> some View {
        modifier(NotchSheet(isPresented: isPresented, fill: fill, sheet: content))
    }
}

// MARK: Histogram range

/// Price/pace range over its own distribution: bars spring-pop in/out of selection,
/// 44pt invisible touch targets on both thumbs, live floating callout pill, magnetic detents.
struct HistogramRange: View {
    var bars: [Double]
    @Binding var low: Double
    @Binding var high: Double
    var tint: Color = UF.ink
    var label: (Double) -> String

    @State private var activeThumb: Int? = nil // 0 = low, 1 = high

    var body: some View {
        GeometryReader { g in
            let w = max(1, g.size.width)
            let n = max(1, bars.count)
            VStack(spacing: 10) {
                HStack(alignment: .bottom, spacing: 2) {
                    ForEach(0..<n, id: \.self) { i in
                        let x = (Double(i) + 0.5) / Double(n)
                        let selected = x >= low && x <= high
                        Capsule()
                            .fill(selected ? tint : tint.opacity(0.20))
                            .frame(height: 8 + 44 * bars[i])
                            .scaleEffect(y: selected ? 1.0 : 0.92, anchor: .bottom)
                            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: selected)
                    }
                }
                .frame(height: 52, alignment: .bottom)

                ZStack(alignment: .leading) {
                    Capsule().fill(tint.opacity(0.16)).frame(height: 8)
                    Capsule()
                        .fill(tint)
                        .frame(width: max(0, (high - low)) * w, height: 8)
                        .offset(x: low * w)

                    thumbView(active: activeThumb == 0, valueText: label(low))
                        .offset(x: low * w - 22)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    activeThumb = 0
                                    let nv = min(high - 0.05, max(0, v.location.x / w))
                                    tick(nv, low)
                                    low = nv
                                }
                                .onEnded { _ in
                                    activeThumb = nil
                                    KitHaptics.shared.play(.magneticDetent(heavy: false))
                                }
                        )

                    thumbView(active: activeThumb == 1, valueText: label(high))
                        .offset(x: high * w - 22)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    activeThumb = 1
                                    let nv = max(low + 0.05, min(1, v.location.x / w))
                                    tick(nv, high)
                                    high = nv
                                }
                                .onEnded { _ in
                                    activeThumb = nil
                                    KitHaptics.shared.play(.magneticDetent(heavy: false))
                                }
                        )
                }
                .frame(height: 44)

                HStack {
                    Text(verbatim: label(low))
                        .font(UFFont.mono(12, bold: true))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .card(UF.bg, radius: 13, elevated: false)
                    Spacer()
                    Text(verbatim: label(high))
                        .font(UFFont.mono(12, bold: true))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .padding(.horizontal, 10)
                        .frame(height: 26)
                        .card(UF.bg, radius: 13, elevated: false)
                }
                .foregroundStyle(UF.ink)
            }
            .frame(width: w)
        }
        .frame(height: 146)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func thumbView(active: Bool, valueText: String) -> some View {
        ZStack {
            Circle()
                .fill(.white)
                .frame(width: active ? 32 : 28, height: active ? 32 : 28)
                .overlay(
                    Image(systemName: "chevron.left.chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                )
                .shadow(color: .black.opacity(active ? 0.34 : 0.24), radius: active ? 10 : 6, y: active ? 4 : 2)
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        .overlay(alignment: .top) {
            if active {
                Text(verbatim: valueText)
                    .font(UFFont.mono(10, bold: true))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .background(.white, in: Capsule())
                    .shadow(color: .black.opacity(0.22), radius: 6, y: 2)
                    .fixedSize()
                    .offset(y: -26)
                    .transition(.scale(scale: 0.75).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.24, dampingFraction: 0.7), value: active)
    }

    private func tick(_ new: Double, _ old: Double) {
        let n = Double(max(1, bars.count))
        if Int(new * n) != Int(old * n) {
            KitHaptics.shared.play(.magneticDetent(heavy: false))
            KitSound.shared.play(.tick, volume: 0.5)
        }
    }
}

// MARK: Arc dial

/// The sleep/prayer-window dial: a 24-hour ring with a seamless wrap-around arc
/// between two draggable 44pt-hit-target handles, live floating time callout, and magnetic detents.
struct ArcDial<Center: View>: View {
    @Binding var start: Double   // hours 0..<24
    @Binding var end: Double
    var gradient: [Color]
    var track: Color = UF.surface
    var hours: [Int] = [0, 6, 12, 18]
    var startSymbol = "moon.fill"
    var endSymbol = "sun.max.fill"
    @ViewBuilder var center: () -> Center

    @State private var draggingHandle: Int?
    @Namespace private var dialSpace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var spanFraction: Double {
        let s = frac(start)
        let e = frac(end)
        let d = e - s
        return d >= 0 ? max(0.02, d) : max(0.02, d + 1.0)
    }

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height)
            let r = max(1, side / 2 - 30)
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            let startDeg = frac(start) * 360 - 90

            ZStack {
                Circle()
                    .fill(track)
                    .frame(width: side - 20, height: side - 20)
                    .overlay(
                        Circle()
                            .strokeBorder(.white.opacity(0.06), lineWidth: 1)
                            .frame(width: side - 20, height: side - 20)
                    )

                ForEach(0..<48, id: \.self) { i in
                    Rectangle()
                        .fill(UF.muted.opacity(i % 12 == 0 ? 0.9 : 0.35))
                        .frame(width: i % 12 == 0 ? 1.4 : 1, height: i % 12 == 0 ? 8 : 4)
                        .offset(y: -(side / 2 - 4))
                        .rotationEffect(.degrees(Double(i) * 7.5))
                }

                ForEach(hours, id: \.self) { h in
                    Text(verbatim: "\(h)")
                        .font(UFFont.mono(11, bold: true))
                        .foregroundStyle(UF.muted)
                        .position(point(Double(h), r: side / 2 + 8, c: c))
                }

                // Seamless single-segment arc rotated to `start`, zero midnight seam!
                Circle()
                    .trim(from: 0, to: spanFraction)
                    .stroke(
                        AngularGradient(
                            colors: gradient,
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(spanFraction * 360)
                        ),
                        style: StrokeStyle(lineWidth: 34, lineCap: .round)
                    )
                    .rotationEffect(.degrees(startDeg))
                    .frame(width: r * 2, height: r * 2)
                    .shadow(color: (gradient.last ?? .white).opacity(0.24), radius: 12)

                dialHandle(symbol: startSymbol, label: T("بداية النافذة", "Window start"),
                           hour: $start, index: 0, radius: r, center: c)

                dialHandle(symbol: endSymbol, label: T("نهاية النافذة", "Window end"),
                           hour: $end, index: 1, radius: r, center: c)

                center()
            }
            .coordinateSpace(name: dialSpace)
        }
        .aspectRatio(1, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func frac(_ h: Double) -> Double {
        (h.truncatingRemainder(dividingBy: 24) + 24).truncatingRemainder(dividingBy: 24) / 24
    }

    private func point(_ h: Double, r: CGFloat, c: CGPoint) -> CGPoint {
        let a = frac(h) * 2 * .pi - .pi / 2
        return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
    }

    private func clockLabel(_ h: Double) -> String {
        let m = (Int((h * 60).rounded()) % (24 * 60) + 24 * 60) % (24 * 60)
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    private func dialHandle(
        symbol: String, label: String, hour: Binding<Double>, index: Int, radius: CGFloat, center: CGPoint
    ) -> some View {
        handle(symbol: symbol, active: draggingHandle == index, hour: hour.wrappedValue)
            .accessibilityLabel(label)
            .accessibilityValue(clockLabel(hour.wrappedValue))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: update(hour, to: hour.wrappedValue + 0.25)
                case .decrement: update(hour, to: hour.wrappedValue - 0.25)
                @unknown default: break
                }
            }
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .named(dialSpace))
                    .onChanged { value in
                        draggingHandle = index
                        let angle = atan2(value.location.y - center.y, value.location.x - center.x) + .pi / 2
                        let hours = (angle / (2 * .pi) * 96).rounded() / 4
                        update(hour, to: hours)
                    }
                    .onEnded { _ in
                        draggingHandle = nil
                        KitHaptics.shared.play(.magneticDetent(heavy: true))
                    }
            )
            .position(point(hour.wrappedValue, r: radius, c: center))
    }

    private func update(_ binding: Binding<Double>, to hours: Double) {
        let newHour = frac(hours) * 24
        guard abs(newHour - binding.wrappedValue) > 0.001 else { return }
        let onHour = hours.truncatingRemainder(dividingBy: 1) == 0
        Feedback.tactile(.magneticDetent(heavy: onHour), cue: .tick, volume: onHour ? 0.75 : 0.45)
        binding.wrappedValue = newHour
    }

    private func handle(symbol: String, active: Bool, hour: Double) -> some View {
        ZStack {
            Circle()
                .fill(.white)
                .frame(width: active ? 34 : 30, height: active ? 34 : 30)
                .shadow(color: .black.opacity(active ? 0.36 : 0.25), radius: active ? 10 : 4, y: active ? 4 : 2)
            Image(systemName: symbol)
                .font(.system(size: active ? 14 : 13, weight: .bold))
                .foregroundStyle(.black.opacity(0.78))
        }
        .frame(width: 44, height: 44)
        .contentShape(Circle())
        .overlay(alignment: .top) {
            if active {
                Text(verbatim: clockLabel(hour))
                    .font(UFFont.mono(11, bold: true))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(.white, in: Capsule())
                    .shadow(color: .black.opacity(0.26), radius: 8, y: 3)
                    .fixedSize()
                    .offset(y: -26)
                    .transition(.scale(scale: 0.75).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : StudioPhysics.tactile, value: active)
    }
}

// MARK: Level gauge (GPU Metal liquid caustics + RTL-native ruler alignment)

/// The lake: the whole surface fills to a level with moving waves, GPU Metal caustic
/// light refraction, and an edge-anchored ruler (hugs leading edge cleanly in both RTL & LTR).
struct LevelGauge<Content: View>: View {
    var level: Double            // 0…1 from the bottom
    var ticks: [String] = []
    var water: [Color]
    var sky: [Color]
    @ViewBuilder var content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { g in
            let h = g.size.height
            let y = h * (1 - level)
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: sky, startPoint: .top, endPoint: .bottom)

                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce)) { tl in
                    let t = reduce ? 0 : tl.date.timeIntervalSinceReferenceDate
                    ZStack {
                        Wave(phase: t * 1.1, amp: 5.5, y: y)
                            .fill(LinearGradient(colors: water.map { $0.opacity(0.55) }, startPoint: .top, endPoint: .bottom))
                        Wave(phase: -t * 0.8 + 1.3, amp: 4.5, y: y + 4)
                            .fill(LinearGradient(colors: water, startPoint: .top, endPoint: .bottom))
                        // Luminous meniscus highlight along the waterline
                        WaveCrest(phase: -t * 0.8 + 1.3, amp: 4.5, y: y + 4)
                            .stroke(Color.white.opacity(0.45), lineWidth: 1.4)
                    }
                }
                .liquidCaustics(waterTopFraction: 1.0 - level, intensity: 0.26, active: !reduce)

                ruler(h: h)
                    .padding(.leading, 14)

                content()
            }
            .animation(.spring(response: 0.9, dampingFraction: 0.82), value: level)
        }
        .ignoresSafeArea()
    }

    private func ruler(h: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(0..<(max(1, ticks.count) * 5), id: \.self) { i in
                HStack(spacing: 6) {
                    Rectangle()
                        .fill(UF.ink.opacity(i % 5 == 0 ? 0.82 : 0.35))
                        .frame(width: i % 5 == 0 ? 18 : 9, height: 1)
                    if i % 5 == 0, i / 5 < ticks.count {
                        Text(verbatim: ticks[i / 5])
                            .font(UFFont.mono(10.5, bold: true))
                            .foregroundStyle(UF.ink.opacity(0.82))
                            .environment(\.layoutDirection, .leftToRight)
                    }
                }
                .frame(height: h * 0.62 / CGFloat(max(1, ticks.count) * 5), alignment: .top)
            }
        }
        .padding(.top, h * 0.16)
        .accessibilityHidden(true)
    }
}

struct Wave: Shape {
    var phase: Double
    var amp: CGFloat
    var y: CGFloat
    var animatableData: CGFloat { get { y } set { y = newValue } }
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: r.maxY))
        for x in stride(from: 0, through: r.width, by: 4) {
            let yy = y + amp * sin(x / max(1, r.width) * 2 * .pi * 1.4 + phase)
                + amp * 0.4 * sin(x / max(1, r.width) * 2 * .pi * 3.1 - phase * 1.7)
            p.addLine(to: CGPoint(x: x, y: yy))
        }
        p.addLine(to: CGPoint(x: r.width, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct WaveCrest: Shape {
    var phase: Double
    var amp: CGFloat
    var y: CGFloat
    var animatableData: CGFloat { get { y } set { y = newValue } }
    func path(in r: CGRect) -> Path {
        var p = Path()
        var first = true
        for x in stride(from: 0, through: r.width, by: 4) {
            let yy = y + amp * sin(x / max(1, r.width) * 2 * .pi * 1.4 + phase)
                + amp * 0.4 * sin(x / max(1, r.width) * 2 * .pi * 3.1 - phase * 1.7)
            if first { p.move(to: CGPoint(x: x, y: yy)); first = false }
            else { p.addLine(to: CGPoint(x: x, y: yy)) }
        }
        return p
    }
}

// MARK: Glow orb

/// The assistant's presence (Voice AI, Travel), rendered by the Orb library
/// (metasidd/Orb, MIT). `energy` 0…1 drives speed and core glow.
struct GlowOrb: View {
    var color: Color
    var size: CGFloat = 200
    var energy: Double = 0.3
    var rings = 7
    var palette: [Color]? = nil
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        OrbView(configuration: OrbConfiguration(
            backgroundColors: palette ?? [color, color.opacity(0.55), .white.opacity(0.35)],
            glowColor: .white,
            coreGlowIntensity: 0.7 + energy * 0.8,
            showBackground: true,
            showWavyBlobs: true,
            showParticles: !reduce,
            showGlowEffects: true,
            showShadow: true,
            speed: reduce ? 0 : 30 + energy * 90))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
