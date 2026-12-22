import SwiftUI

/// The frosted cream card from the reference: a translucent warm surface over the morning
/// wash, a light edge along the top where the studio light catches it, and one soft warm
/// shadow offset downward. Elevation is the shadow; the edge is light, not a border.
struct SoftCardModifier: ViewModifier {
    var padding: CGFloat
    var radius: CGFloat
    var lifted: Bool
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            // Every card's inset is a fifth tighter than its call site asks: the app read too padded at 320 pt.
            .padding(padding == 0 ? 0 : max(8, (padding * 0.9).rounded()))
            .background {
                if AzmTheme.isProStyle {
                    shape.fill(AzmColor.card.opacity(0.94))
                        .overlay {
                            shape.strokeBorder(
                                LinearGradient(colors: [Color.white.opacity(0.09), UF.line.opacity(0.5)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 1)
                        }
                        .shadow(color: Color.black.opacity(lifted ? 0.18 : 0),
                                radius: lifted ? 22 : 14, x: 0, y: lifted ? 14 : 8)
                } else {
                    shape.fill(AzmColor.card.opacity(scheme == .dark ? 0.86 : 0.74))
                        .background(shape.fill(.ultraThinMaterial).opacity(scheme == .dark ? 0.5 : 0.9))
                        .overlay {
                            shape.strokeBorder(
                                LinearGradient(colors: [Color.white.opacity(scheme == .dark ? 0.10 : 0.95), Color.white.opacity(0)],
                                               startPoint: .top, endPoint: .center),
                                lineWidth: 1)
                        }
                        .shadow(color: AzmColor.shadow.opacity(scheme == .dark ? 0.45 : (lifted ? 0.09 : 0.035)),
                                radius: lifted ? 22 : 16, x: 0, y: lifted ? 14 : 8)
                }
            }
    }
}

extension View {
    func softCard(padding: CGFloat = 16, radius: CGFloat = AzmMetric.card, lifted: Bool = false) -> some View {
        modifier(SoftCardModifier(padding: padding, radius: radius, lifted: lifted))
    }
}

/// A small soft square holding a tinted SF Symbol (quick actions, meal checks, set rows).
struct IconTile: View {
    var symbol: String
    var tint: Color
    var fill: Color
    var size: CGFloat = 40

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            .fill(fill)
            .frame(width: (size * 0.86).rounded(), height: (size * 0.86).rounded())
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.86 * 0.44, weight: .semibold))
                    .foregroundStyle(tint)
                    .symbolRenderingMode(.hierarchical)
            }
            .accessibilityHidden(true)
    }
}

/// Sheets and full-screen covers don't reliably inherit the root's layout direction and locale,
/// so every presented view re-applies them (Arabic must stay right-to-left inside a sheet too).
struct PresentedEnvironment: ViewModifier {
    @ObservedObject private var locale = Locale_.shared
    func body(content: Content) -> some View {
        content
            .environment(\.layoutDirection, locale.lang.direction)
            .environment(\.locale, Locale(identifier: locale.lang == .ar ? "ar_SA@numbers=latn" : "en_US"))
            .preferredColorScheme(locale.schemeOverride)
            .tint(AzmColor.tealDeep)
    }
}

extension View {
    func presented() -> some View { modifier(PresentedEnvironment()) }
}
