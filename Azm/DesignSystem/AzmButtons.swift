import SwiftUI

/// The pill buttons from the reference: a lit gradient (light at the top, as if from the
/// studio key light), a soft coloured shadow under it, and a press that sinks.
struct AzmButtonStyle: ButtonStyle {
    enum Tone { case teal, coral, quiet }
    var tone: Tone = .teal
    var height: CGFloat = 56
    var expands = true

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AzmFont.body(17, .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .foregroundStyle(foreground)
            .padding(.horizontal, 22)
            .frame(maxWidth: expands ? .infinity : nil)
            .frame(height: height)
            .background {
                Capsule(style: .continuous)
                    .fill(fill)
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(LinearGradient(colors: [.white.opacity(strokeTopOpacity), .clear],
                                                         startPoint: .top, endPoint: .center), lineWidth: 1)
                    }
                    .shadow(color: shadow.opacity(configuration.isPressed ? 0.12 : 0.3),
                            radius: configuration.isPressed ? 6 : 14, y: configuration.isPressed ? 3 : 8)
            }
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(configuration.isPressed ? .spring(response: 0.18, dampingFraction: 0.8)
                                               : .spring(response: 0.4, dampingFraction: 0.6),
                       value: configuration.isPressed)
            .contentShape(Capsule())
    }

    private var foreground: Color {
        switch tone {
        case .teal: AzmColor.onAccent
        case .coral: .white
        case .quiet: UF.ink
        }
    }

    private var strokeTopOpacity: Double {
        if tone == .quiet { return scheme == .dark ? 0.12 : 0.9 }
        return AzmTheme.isProStyle && tone == .teal ? 0.25 : 0.35
    }

    private var fill: AnyShapeStyle {
        switch tone {
        case .teal: AnyShapeStyle(LinearGradient(colors: AzmColor.accentGradientColors, startPoint: .top, endPoint: .bottom))
        case .coral: AnyShapeStyle(LinearGradient(colors: AzmColor.coralGradientColors, startPoint: .top, endPoint: .bottom))
        case .quiet: AnyShapeStyle(AzmColor.card)
        }
    }

    private var shadow: Color {
        switch tone {
        case .teal: AzmColor.tealDeep
        case .coral: AzmColor.coral
        case .quiet: AzmColor.shadow
        }
    }
}

extension ButtonStyle where Self == AzmButtonStyle {
    static var azm: AzmButtonStyle { AzmButtonStyle() }
    static var azmCoral: AzmButtonStyle { AzmButtonStyle(tone: .coral) }
    static var azmQuiet: AzmButtonStyle { AzmButtonStyle(tone: .quiet) }
}

/// "Get started" with the contrasting arrow disc riding inside the pill, like the reference.
struct ArrowPillLabel: View {
    var title: String
    var body: some View {
        HStack(spacing: 14) {
            Text(title)
            Circle()
                .fill(AzmColor.onAccent)
                .frame(width: 34, height: 34)
                .overlay {
                    Image(systemName: "arrow.forward")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(AzmColor.tealDeep)
                }
        }
    }
}

/// A round soft icon button for headers (back, more, bell, settings).
struct SoftIconButton: View {
    var symbol: String
    var label: String
    var size: CGFloat = 44
    var flips = false
    var action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button {
            Feedback.play(.tap)
            action()
        } label: {
            // Drawn at 38 pt, touched at 44 pt.
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(UF.ink)
                .flipsForRightToLeftLayoutDirection(flips)
                .frame(width: size - 6, height: size - 6)
                .background(Circle().fill(AzmColor.card.opacity(AzmTheme.isProStyle ? 0.95 : 0.8)))
                .overlay(Circle().strokeBorder(scheme == .dark ? UF.line : Color.white.opacity(0.7), lineWidth: 0.75))
                .shadow(color: AzmColor.shadow.opacity(0.08), radius: 6, y: 3)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.92))
        .accessibilityLabel(label)
    }
}
