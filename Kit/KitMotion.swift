import SwiftUI

enum Motion {
    static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.82)
    static let smooth = Animation.spring(response: 0.48, dampingFraction: 0.88)
    static let bouncy = Animation.spring(response: 0.46, dampingFraction: 0.62)
    static let enter = Animation.timingCurve(0.16, 1, 0.3, 1, duration: 0.8)
    static let exit = Animation.timingCurve(0.4, 0, 1, 1, duration: 0.2)
    static func stagger(_ i: Int, step: Double = 0.045, cap: Double = 0.4) -> Double { min(cap, Double(i) * step) }
}

/// Masked rise from below the baseline with a short blur: the default entrance for type.
struct RiseModifier: ViewModifier {
    var shown: Bool; var delay: Double; var distance: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        let travel = !shown && !reduce
        content
            .offset(y: travel ? distance : 0)
            .blur(radius: travel ? 6 : 0)
            .opacity(shown ? 1 : 0)
            .animation(reduce ? .easeOut(duration: 0.25) : Motion.enter.delay(delay), value: shown)
    }
}

extension View {
    func rise(_ shown: Bool, delay: Double = 0, distance: CGFloat = 18) -> some View {
        modifier(RiseModifier(shown: shown, delay: delay, distance: distance))
    }
    /// Runs `action` once on first appearance (entrances, launch sequences).
    func onFirstAppear(_ action: @escaping () -> Void) -> some View { modifier(FirstAppear(action: action)) }
}

private struct FirstAppear: ViewModifier {
    let action: () -> Void
    @State private var done = false
    func body(content: Content) -> some View {
        content.onAppear { guard !done else { return }; done = true; action() }
    }
}

/// Press: scale + darken, springy release. Plays a cue on press-up if given.
struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    @Environment(\.accessibilityReduceMotion) private var reduce
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduce ? scale : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(configuration.isPressed ? .spring(response: 0.18, dampingFraction: 0.8)
                                               : .spring(response: 0.36, dampingFraction: 0.55),
                       value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
    static func press(_ s: CGFloat) -> PressStyle { PressStyle(scale: s) }
}
