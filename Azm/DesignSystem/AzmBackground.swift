import SwiftUI

/// The morning wash behind every screen: mint from the upper left (where the light is),
/// warm cream through the middle, peach settling in the lower right. In dark mode the same
/// three hues are kept as deep tints so the app still reads as the same place at night.
struct AzmBackground: View {
    var tone: Tone = .morning
    @Environment(\.colorScheme) private var scheme

    enum Tone { case morning, warm, cool }

    var body: some View {
        ZStack {
            LinearGradient(stops: stops, startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color.white.opacity(scheme == .dark ? 0.04 : 0.55), .clear],
                           center: .init(x: 0.18, y: 0.05), startRadius: 4, endRadius: 360)
            RadialGradient(colors: [peach.opacity(scheme == .dark ? 0.18 : 0.35), .clear],
                           center: .init(x: 0.95, y: 0.92), startRadius: 10, endRadius: 420)
        }
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var mint: Color { scheme == .dark ? Color(hex: 0x10241F) : Color(hex: 0xD2EDE3) }
    private var cream: Color { scheme == .dark ? Color(hex: 0x111614) : Color(hex: 0xF6F0E7) }
    private var peach: Color { scheme == .dark ? Color(hex: 0x2A1B15) : Color(hex: 0xF8D9C4) }

    private var stops: [Gradient.Stop] {
        switch tone {
        case .morning: [.init(color: mint, location: 0), .init(color: cream, location: 0.48), .init(color: peach, location: 1)]
        case .warm: [.init(color: cream, location: 0), .init(color: cream, location: 0.35), .init(color: peach, location: 1)]
        case .cool: [.init(color: mint, location: 0), .init(color: cream, location: 0.7), .init(color: cream, location: 1)]
        }
    }
}
