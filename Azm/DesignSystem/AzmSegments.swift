import SwiftUI

struct AzmSegments<Choice: Hashable>: View {
    let choices: [Choice]
    @Binding var selection: Choice
    let title: (Choice) -> String
    @Namespace private var segment
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        HStack(spacing: 2) {
            ForEach(choices, id: \.self) { choice in
                let active = selection == choice
                Button {
                    guard !active else { return }
                    Feedback.play(.select)
                    withAnimation(reduced ? nil : .spring(response: 0.3, dampingFraction: 0.9)) { selection = choice }
                } label: {
                    Text(title(choice))
                        .font(AzmFont.body(14, active ? .bold : .medium))
                        .lineLimit(2).minimumScaleFactor(0.8)
                        .foregroundStyle(active ? AzmColor.onAccent : UF.ink)
                        .frame(maxWidth: .infinity, minHeight: AzmMetric.touchTarget)
                        .background {
                            if active {
                                Capsule().fill(AzmColor.tealDeep)
                                    .matchedGeometryEffect(id: "segment", in: segment)
                            }
                        }
                        .contentShape(Capsule())
                }
                .accessibilityAddTraits(active ? .isSelected : [])
                .buttonStyle(UFPressStyle(scale: 0.98))
            }
        }
        .padding(4)
        .background(AzmColor.card, in: Capsule())
        .overlay(Capsule().strokeBorder(UF.line, lineWidth: 1))
    }
}
