import SwiftUI

/// Particles spiralling into the orb on a tilted disc: NeverMind's black hole
/// swallowing the link. Drawn in two layers, the far half behind the orb and
/// the near half in front of it, so the disc wraps the sphere.
///
/// Deterministic: each particle's orbit comes from its index, and time alone
/// moves it, so the field looks the same on every run.
struct UFAccretionDisk: View {
    var orbSize: CGFloat
    var running: Bool
    var front: Bool
    var tint: Color = UF.accentFill
    var count = 72

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !running)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = orbSize / 2
                for i in 0..<count {
                    let h1 = hash(i, 1), h2 = hash(i, 2), h3 = hash(i, 3), h4 = hash(i, 4)
                    // life runs 0 → 1 as the particle falls from the outer disc to the rim
                    let life = (t * (0.16 + 0.12 * h1) + h2).truncatingRemainder(dividingBy: 1)
                    let r = radius * (1.62 - 0.58 * life)
                    let angle = h3 * 2 * .pi + t * (0.5 + 1.4 * life) + life * 3.4
                    let near = sin(angle) > 0
                    guard near == front else { continue }
                    let x = cos(angle) * r
                    let y = sin(angle) * r * 0.3
                    let d = (1.0 + 2.4 * h4) * (0.6 + 0.8 * life)
                    let alpha = sin(life * .pi) * (0.35 + 0.65 * h4)
                    let rect = CGRect(x: center.x + x - d / 2, y: center.y + y - d / 2, width: d, height: d)
                    canvas.fill(Path(ellipseIn: rect), with: .color(tint.opacity(alpha)))
                }
            }
        }
        .frame(width: orbSize * 1.75, height: orbSize * 1.75)
        .environment(\.layoutDirection, .leftToRight)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func hash(_ i: Int, _ salt: Int) -> Double {
        var x = UInt64(truncatingIfNeeded: i &* 2_654_435_761 &+ salt &* 40_503)
        x ^= x >> 13
        x = x &* 0x5bd1e995
        x ^= x >> 15
        return Double(x % 10_000) / 10_000
    }
}

/// Progress as a lit arc: a gradient trail that brightens toward a glowing
/// head, over a faint full track.
struct UFProgressRing: View {
    var progress: Double
    var diameter: CGFloat
    var lineWidth: CGFloat = 7
    var live: Bool
    var tint: Color = UF.accentFill

    var body: some View {
        let p = max(0.001, min(1, progress))
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.07), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: p)
                .stroke(
                    AngularGradient(
                        colors: [tint.opacity(0.1), tint.opacity(0.75), tint],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * p)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

            // the head
            Circle()
                .fill(Color.white)
                .frame(width: lineWidth * 0.9, height: lineWidth * 0.9)
                .shadow(color: tint, radius: live ? 8 : 2)
                .shadow(color: tint.opacity(0.8), radius: live ? 16 : 0)
                .offset(x: diameter / 2)
                .rotationEffect(.degrees(360 * p))
                .opacity(progress > 0.005 && progress < 0.999 ? 1 : 0)
        }
        .rotationEffect(.degrees(-90))
        .frame(width: diameter, height: diameter)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

struct UFShockwave {
    var scale: CGFloat = 1
    var opacity: Double = 0
}
