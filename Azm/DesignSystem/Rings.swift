import SwiftUI

/// The day's ring: a teal sweep with a rounded head that carries a small bright bead, drawn
/// from twelve o'clock clockwise in both languages (a clock face does not mirror).
struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 12
    var tint: Color = AzmColor.teal
    var track: Color = AzmColor.track
    var delay: Double = 0.15

    @State private var shown = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, shown))
                .stroke(AngularGradient(colors: [tint.opacity(0.55), tint], center: .center,
                                        startAngle: .degrees(0), endAngle: .degrees(360 * max(0.05, shown))),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: tint.opacity(0.35), radius: 6, y: 3)
            GeometryReader { geo in
                let r = min(geo.size.width, geo.size.height) / 2
                let a = Angle.degrees(360 * shown - 90).radians
                Circle()
                    .fill(.white)
                    .frame(width: lineWidth * 0.42, height: lineWidth * 0.42)
                    .position(x: geo.size.width / 2 + cos(a) * r, y: geo.size.height / 2 + sin(a) * r)
                    .opacity(shown > 0.02 ? 1 : 0)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .padding(lineWidth / 2)
        .onAppear { animate(to: progress) }
        .onChange(of: progress) { _, new in animate(to: new, after: 0) }
        .accessibilityElement()
        .accessibilityValue(Text(verbatim: "\(Int((progress * 100).rounded()))%"))
    }

    private func animate(to value: Double, after: Double? = nil) {
        let clamped = min(1, max(0, value))
        if reduceMotion { shown = clamped; return }
        withAnimation(.timingCurve(0.16, 1, 0.3, 1, duration: 1.2).delay(after ?? delay)) { shown = clamped }
    }
}

/// Three concentric rings (move, exercise, stand style) for the activity screen.
struct ActivityRings: View {
    struct Ring: Identifiable { let id: Int; var progress: Double; var tint: Color }
    var rings: [Ring]
    var lineWidth: CGFloat = 13
    var gap: CGFloat = 4

    var body: some View {
        ZStack {
            ForEach(rings) { ring in
                let inset = CGFloat(ring.id) * (lineWidth + gap)
                ProgressRing(progress: ring.progress, lineWidth: lineWidth, tint: ring.tint,
                             track: ring.tint.opacity(0.14), delay: 0.15 + Double(ring.id) * 0.12)
                    .padding(inset)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// The small macro ring under carbs/protein/fat, with its percent inside.
struct MiniRing: View {
    var progress: Double
    var tint: Color
    var size: CGFloat = 38

    var body: some View {
        ProgressRing(progress: progress, lineWidth: 4, tint: tint, track: tint.opacity(0.16), delay: 0.3)
            .frame(width: size, height: size)
            .overlay {
                Text(verbatim: "\(Int((progress * 100).rounded()))%")
                    .font(AzmFont.number(9, .medium))
                    .foregroundStyle(UF.muted)
            }
    }
}
