import SwiftUI

/// A clear − n + control: big targets, the number between them, the minus dimmed when it can't go lower.
struct CountStepper: View {
    var value: Int
    var canDecrease: Bool = true
    var canIncrease: Bool = true
    var decrease: () -> Void
    var increase: () -> Void
    var label: String
    var format: (Int) -> String = { "\($0)" }

    var body: some View {
        HStack(spacing: 2) {
            button("minus", enabled: canDecrease, action: decrease)
            Text(verbatim: format(value))
                .font(AzmFont.number(17, .semibold)).foregroundStyle(UF.ink)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(value)))
                .frame(minWidth: 34)
            button("plus", enabled: canIncrease, action: increase)
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(Text(verbatim: format(value)))
        .accessibilityAdjustableAction { dir in
            if dir == .increment, canIncrease { increase() }
            if dir == .decrement, canDecrease { decrease() }
        }
    }

    private func button(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Feedback.play(.tick)
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(enabled ? UF.ink : UF.muted.opacity(0.35))
                .frame(width: 34, height: 34)
                .background(Circle().fill(AzmColor.card))
                .overlay(Circle().strokeBorder(UF.line, lineWidth: 0.75))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .buttonRepeatBehavior(.enabled)
        .disabled(!enabled)
    }
}
