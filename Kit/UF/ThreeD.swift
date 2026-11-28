import SwiftUI

// MARK: - Orb

struct UFOrb: View {
    var size: CGFloat = 96
    var ring: Double? = nil
    var tint: Color = UF.accentFill
    var dark = true

    var body: some View {
        ZStack {
            if dark, let render = UFImages.asset("ufuq-orb") {
                // Cycles render from Design/Blender/orb: lacquered black, key
                // light upper left, a thin gold horizon in its reflection.
                Image(uiImage: render)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: size, height: size)
            } else {
                drawn
            }

            if let ring {
                Circle()
                    .trim(from: 0, to: max(0.001, ring))
                    .stroke(tint, style: StrokeStyle(lineWidth: max(3, size * 0.045), lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(-size * 0.07)
            }
        }
        .frame(width: size, height: size)
        // Physical light does not flip with the interface language.
        .environment(\.layoutDirection, .leftToRight)
        .shadow(color: .black.opacity(dark ? 0.45 : 0.18), radius: size * 0.20, y: size * 0.10)
        .accessibilityHidden(true)
    }

    /// The drawn orb: used in light mode and when the render is missing.
    private var drawn: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: dark
                            ? [Color(hex: 0x34383D), Color(hex: 0x111417), Color(hex: 0x040506)]
                            : [Color.white, Color(hex: 0xE9E2D6), Color(hex: 0xD8CFC0)],
                        center: UnitPoint(x: 0.36, y: 0.28),
                        startRadius: 1,
                        endRadius: size * 0.68
                    )
                )

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.22), .clear, .clear, .white.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )

            Ellipse()
                .fill(.white.opacity(dark ? 0.16 : 0.45))
                .frame(width: size * 0.20, height: size * 0.075)
                .blur(radius: size * 0.035)
                .offset(x: -size * 0.15, y: -size * 0.30)

            // reflected light on the lower lip
            Circle()
                .stroke(
                    LinearGradient(colors: [.clear, .white.opacity(dark ? 0.13 : 0.3)],
                                   startPoint: .center, endPoint: .bottom),
                    lineWidth: 1.4
                )
                .blur(radius: 0.8)
        }
    }
}

// MARK: - Cloud cluster

/// The app icon grammar of the original: three overlapping spheres and a disc,
/// lit from the upper left, with a flat colour behind.
struct UFCloudCluster: View {
    var size: CGFloat = 88
    var cloud: Color = UF.ink
    var disc: Color = UF.accentFill
    var showsDisc = true

    var body: some View {
        ZStack {
            if showsDisc {
                Circle()
                    .fill(
                        RadialGradient(colors: [disc.opacity(0.95), disc], center: .init(x: 0.35, y: 0.3), startRadius: 1, endRadius: size * 0.5)
                    )
                    .frame(width: size * 0.62, height: size * 0.62)
                    .offset(x: size * 0.13, y: -size * 0.17)
            }

            sphere(size * 0.40, color: cloud).offset(x: -size * 0.22, y: size * 0.02)
            sphere(size * 0.50, color: cloud).offset(x: size * 0.01, y: -size * 0.05)
            sphere(size * 0.34, color: cloud).offset(x: size * 0.25, y: size * 0.05)
        }
        .frame(width: size, height: size)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func sphere(_ diameter: CGFloat, color: Color) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(0.98), color, color.opacity(0.82)],
                    center: .init(x: 0.33, y: 0.26),
                    startRadius: 1,
                    endRadius: diameter * 0.72
                )
            )
            .frame(width: diameter, height: diameter)
            .overlay(
                Circle()
                    .stroke(.white.opacity(0.14), lineWidth: 0.75)
            )
            .shadow(color: .black.opacity(0.16), radius: diameter * 0.14, y: diameter * 0.08)
    }
}

struct UFAppIcon: View {
    var size: CGFloat = 64
    var background: Color
    var cloud: Color
    var disc: Color
    var showsDisc = true

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
            .fill(background)
            .frame(width: size, height: size)
            .overlay(
                UFCloudCluster(size: size * 0.82, cloud: cloud, disc: disc, showsDisc: showsDisc)
                    .offset(y: size * 0.02)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
                    .stroke(.white.opacity(0.10), lineWidth: 0.75)
            )
            .shadow(color: .black.opacity(0.18), radius: size * 0.10, y: size * 0.06)
            .accessibilityHidden(true)
    }
}

// MARK: - Weather marks for data

struct UFRainMark: View {
    var size: CGFloat = 44
    var tint: Color = UF.blue
    /// When true the strokes fall on a loop, each on its own phase.
    var falling = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !falling)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<4, id: \.self) { i in
                    let phase = falling ? (t * 0.9 + Double(i) * 0.27).truncatingRemainder(dividingBy: 1) : 0.5
                    Capsule()
                        .fill(tint)
                        .frame(width: size * 0.075, height: size * (0.30 - Double(i % 2) * 0.10))
                        .offset(x: size * (-0.24 + CGFloat(i) * 0.16),
                                y: size * (0.06 + CGFloat(i % 2) * 0.10) + (falling ? size * CGFloat(phase - 0.5) * 0.5 : 0))
                        .opacity(falling ? sin(phase * .pi) : 1)
                        .rotationEffect(.degrees(12))
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityHidden(true)
    }
}

struct UFSparkLine: View {
    var values: [Double]
    var tint: Color = UF.blue
    var lineWidth: CGFloat = 2

    var body: some View {
        GeometryReader { geo in
            let lo = values.min() ?? 0
            let hi = values.max() ?? 1
            let span = max(0.001, hi - lo)
            Path { path in
                for (i, v) in values.enumerated() {
                    let x = geo.size.width * CGFloat(i) / CGFloat(max(1, values.count - 1))
                    let y = geo.size.height * (1 - CGFloat((v - lo) / span))
                    if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}
