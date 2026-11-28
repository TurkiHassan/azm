import SwiftUI

enum TabBarStyle {
    case pill
    case orb
}

/// Each tab keeps its own slot, so the icon, label and scrub target stay aligned.
struct FloatingTabBar<Tab: Hashable>: View {
    @Binding var selection: Tab
    var tabs: [Tab]
    var icon: (Tab) -> String
    var title: (Tab) -> String
    var style: TabBarStyle = .pill
    var barFill: Color = Color(hex: 0x16181B)
    var activeFill: Color = .white
    var activeInk: Color = Color(hex: 0x16181B)
    var idleInk: Color = .white.opacity(0.76)
    var orb: AnyView? = nil
    var orbLabel: String = T("إجراء سريع", "Quick action")
    var orbSelected = false
    var orbAction: (() -> Void)? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.layoutDirection) private var direction
    @State private var itemsWidth: CGFloat = 0
    @Namespace private var selectionSpace

    var body: some View {
        dockItems
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { itemsWidth = $0 }
            .gesture(scrubGesture, including: style == .pill ? .all : .subviews)
            .padding(5)
            .background {
                if #available(iOS 26.0, *), !reduceTransparency, contrast == .standard {
                    Capsule()
                        .fill(.clear)
                        .glassEffect(.regular.tint(barFill.opacity(0.84)), in: .capsule)
                } else {
                    Capsule().fill(barFill)
                }
            }
            .overlay {
                Capsule()
                    .strokeBorder(.white.opacity(contrast == .increased ? 0.46 : 0.19), lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.24), radius: 16, y: 7)
            .frame(maxWidth: 460)
            .padding(.horizontal, Native.gutter)
            .padding(.bottom, 8 + QA.bottom)
            .animation(reduceMotion ? nil : StudioPhysics.tactile, value: selection)
    }

    private var dockItems: some View {
        HStack(spacing: 0) {
            if style == .orb {
                let half = tabs.count / 2
                ForEach(tabs.prefix(half), id: \.self) { item(for: $0) }
                orbButton
                ForEach(tabs.suffix(tabs.count - half), id: \.self) { item(for: $0) }
            } else {
                ForEach(tabs, id: \.self) { item(for: $0) }
            }
        }
        .contentShape(Rectangle())
    }

    private func item(for tab: Tab) -> some View {
        let selected = tab == selection

        return Button {
            Feedback.play(selected ? .tap : .select)
            selection = tab
        } label: {
            VStack(spacing: 2) {
                Image(systemName: icon(tab))
                    .font(.system(size: 17, weight: selected ? .semibold : .medium))
                    .frame(height: 22)

                Text(title(tab))
                    .font(UFFont.body(11, .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(selected ? activeInk : idleInk)
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 53)
            .background {
                if selected {
                    Capsule()
                        .fill(activeFill)
                        .matchedGeometryEffect(id: "selectedTab", in: selectionSpace)
                        .padding(.horizontal, 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.93))
        .accessibilityLabel(title(tab))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("dock.\(tab)")
    }

    private var orbButton: some View {
        Button {
            Feedback.tactile(.magneticDetent(heavy: true), cue: .open)
            orbAction?()
        } label: {
            VStack(spacing: 0) {
                (orb ?? AnyView(GlowOrb(color: activeFill, size: 53)))
                    .frame(width: 52, height: orbSelected ? 46 : 52)
                    .accessibilityHidden(true)

                if orbSelected {
                    Capsule()
                        .fill(activeFill)
                        .frame(width: 15, height: 3)
                }
            }
            .frame(width: 56, height: 53)
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.91))
        .accessibilityLabel(orbLabel)
        .accessibilityAddTraits(orbSelected ? .isSelected : [])
        .accessibilityIdentifier("dock.orb")
    }

    private var scrubGesture: some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { value in
                guard !tabs.isEmpty, itemsWidth > 0,
                      abs(value.translation.width) > abs(value.translation.height) * 1.1
                else { return }

                let fraction = min(0.999, max(0, value.location.x / itemsWidth))
                let index = Int(fraction * CGFloat(tabs.count))
                let target = tabs[direction == .rightToLeft ? tabs.count - 1 - index : index]
                guard target != selection else { return }
                Feedback.tactile(.magneticDetent(heavy: false), cue: .tick)
                selection = target
            }
    }
}
