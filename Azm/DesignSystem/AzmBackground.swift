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
            if AzmTheme.isProStyle {
                LinearGradient(stops: proStops, startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color(hex: 0x00E5FF).opacity(0.055), .clear],
                               center: .init(x: 0.14, y: 0.06), startRadius: 4, endRadius: 340)
                RadialGradient(colors: [Color(hex: 0xCCFF00).opacity(0.038), .clear],
                               center: .init(x: 0.92, y: 0.88), startRadius: 10, endRadius: 380)
            } else {
                LinearGradient(stops: stops, startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color.white.opacity(scheme == .dark ? 0.04 : 0.55), .clear],
                               center: .init(x: 0.18, y: 0.05), startRadius: 4, endRadius: 360)
                RadialGradient(colors: [peach.opacity(scheme == .dark ? 0.18 : 0.35), .clear],
                               center: .init(x: 0.95, y: 0.92), startRadius: 10, endRadius: 420)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var proStops: [Gradient.Stop] {
        switch tone {
        case .morning: [.init(color: Color(hex: 0x0E121A), location: 0), .init(color: Color(hex: 0x0B0D11), location: 0.52), .init(color: Color(hex: 0x0D1017), location: 1)]
        case .warm: [.init(color: Color(hex: 0x0B0D11), location: 0), .init(color: Color(hex: 0x0C0E14), location: 0.5), .init(color: Color(hex: 0x10131C), location: 1)]
        case .cool: [.init(color: Color(hex: 0x0E131D), location: 0), .init(color: Color(hex: 0x0B0D11), location: 0.65), .init(color: Color(hex: 0x0B0D11), location: 1)]
        }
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
