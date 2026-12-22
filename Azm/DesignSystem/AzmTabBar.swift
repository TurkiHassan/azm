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
                            .font(.system(size: 19, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? UF.accent : UF.muted)
                            .symbolEffect(.bounce, value: on)
                            .frame(height: 22)
                        Text(title(tab))
                            .font(AzmFont.body(11, on ? .bold : .medium))
                            .foregroundStyle(on ? UF.accent : UF.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: AzmMetric.tabBarHeight)
                    .background {
                        if on {
                            Capsule().fill(AzmColor.tealSoft.opacity(AzmTheme.isProStyle ? 0.9 : 0.75))
                                .padding(.horizontal, 2).padding(.vertical, 5)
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
                .fill(AzmColor.tabBarFill.opacity(AzmTheme.isProStyle ? 0.94 : (scheme == .dark ? 0.92 : 0.86)))
                .background(Capsule(style: .continuous).fill(.ultraThinMaterial))
                .overlay(Capsule(style: .continuous).strokeBorder(Color.white.opacity(scheme == .dark ? 0.08 : 0.9), lineWidth: 0.75))
                .shadow(color: AzmColor.shadow.opacity(scheme == .dark ? 0.5 : 0.14), radius: 20, y: 10)
        }
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.8), value: selection)
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
        .background { LinearGradient(colors: [.clear, UF.bg], startPoint: .top, endPoint: .bottom).ignoresSafeArea(edges: .bottom).allowsHitTesting(false) }
    }
}

/// Use the local profile, even before the user chooses a name.
struct Avatar: View {
    var size: CGFloat = 44
    @Environment(AzmStore.self) private var store

    var body: some View {
        let initial = store.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)
        Circle().fill(AzmColor.tealSoft)
            .frame(width: size, height: size)
            .overlay {
                if initial.isEmpty {
                    Image(systemName: "person.fill").foregroundStyle(UF.accent)
                } else {
                    Text(String(initial)).font(AzmFont.display(25, .bold)).foregroundStyle(UF.accent)
                }
            }
            .overlay(Circle().strokeBorder(UF.accent.opacity(0.3), lineWidth: 1))
            .accessibilityHidden(true)
    }
}

/// Filter chip as in the reference: teal filled pill when on, soft cream when off.
struct FilterChip: View {
    var title: String
    var on: Bool
    var action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button {
            Feedback.play(.select)
            action()
        } label: {
            Text(title)
                .font(AzmFont.body(13, on ? .semibold : .medium))
                .foregroundStyle(on ? AzmColor.onAccent : UF.ink.opacity(0.75))
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background {
                    Capsule().fill(on ? AnyShapeStyle(LinearGradient(colors: AzmColor.accentGradientColors, startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(AzmColor.card.opacity(AzmTheme.isProStyle ? 0.92 : 0.7)))
                        .shadow(color: on ? AzmColor.tealDeep.opacity(0.3) : .clear, radius: 8, y: 4)
                }
                .overlay(Capsule().strokeBorder(on ? .clear : (scheme == .dark ? UF.line : Color.white.opacity(0.8)), lineWidth: 0.75))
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
