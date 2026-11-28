import SwiftUI

/// A floating cream bar, as in the reference: outline symbols, the selected one filled in
/// teal with its word under it. Ufuq's travelling dot stretches between tabs as you switch.
struct AzmTabBar<Tab: Hashable>: View {
    @Binding var selection: Tab
    var tabs: [Tab]
    var icon: (Tab) -> String
    var title: (Tab) -> String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Namespace private var glow

    private var index: Int { tabs.firstIndex(of: selection) ?? 0 }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs, id: \.self) { tab in
                let on = tab == selection
                Button {
                    guard tab != selection else { return }
                    Feedback.play(.select)
                    selection = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: on ? icon(tab) + ".fill" : icon(tab))
                            .font(.system(size: 17, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? AzmColor.tealDeep : UF.muted)
                            .symbolEffect(.bounce, value: on)
                            .frame(height: 22)
                        Text(title(tab))
                            .font(AzmFont.body(10, on ? .bold : .medium))
                            .foregroundStyle(on ? UF.accent : UF.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: AzmMetric.tabBarHeight)
                    .background {
                        if on {
                            Capsule().fill(AzmColor.tealSoft.opacity(0.75))
                                .padding(.horizontal, 6).padding(.vertical, 8)
                                .matchedGeometryEffect(id: "glow", in: glow)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(UFPressStyle(scale: 0.9))
                .accessibilityLabel(title(tab))
                .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(.horizontal, 6)
        .background {
            Capsule(style: .continuous)
                .fill(AzmColor.card.opacity(scheme == .dark ? 0.92 : 0.86))
                .background(Capsule(style: .continuous).fill(.ultraThinMaterial))
                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(scheme == .dark ? 0.08 : 0.9), lineWidth: 0.75))
                .shadow(color: AzmColor.shadow.opacity(scheme == .dark ? 0.5 : 0.14), radius: 20, y: 10)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.8), value: selection)
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }
}

/// Header greeting avatar: a photo in a soft ring with a teal status bead.
struct Avatar: View {
    var size: CGFloat = 44
    var body: some View {
        Picture(name: "avatar", fallback: AzmColor.tealSoft)
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
            .shadow(color: AzmColor.shadow.opacity(0.12), radius: 6, y: 3)
            .accessibilityHidden(true)
    }
}

/// Filter chip as in the reference: teal filled pill when on, soft cream when off.
struct FilterChip: View {
    var title: String
    var on: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Feedback.play(.select)
            action()
        } label: {
            Text(title)
                .font(AzmFont.body(13, on ? .semibold : .medium))
                .foregroundStyle(on ? .white : UF.ink.opacity(0.75))
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background {
                    Capsule().fill(on ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x25A385), Color(hex: 0x117A62)], startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(AzmColor.card.opacity(0.7)))
                        .shadow(color: on ? AzmColor.tealDeep.opacity(0.3) : .clear, radius: 8, y: 4)
                }
                .overlay(Capsule().strokeBorder(Color.white.opacity(on ? 0 : 0.8), lineWidth: 0.75))
                .frame(minHeight: 44)
                .contentShape(Capsule())
        }
        .buttonStyle(UFPressStyle(scale: 0.94))
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Section title with an optional quiet action on the trailing side.
struct SectionHeader: View {
    var title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(AzmFont.display(18, .bold))
                .foregroundStyle(UF.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            if let action, let onAction {
                Button {
                    Feedback.play(.tap)
                    onAction()
                } label: {
                    Text(action)
                        .font(AzmFont.body(13, .medium))
                        .foregroundStyle(UF.accent)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
        }
    }
}
