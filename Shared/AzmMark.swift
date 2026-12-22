import SwiftUI

/// The app's own mark (a lifter: a head and two raised arms), used wherever the widgets, the Live
/// Activity and the Dynamic Island need to say "this is Azm". Takes the surrounding colour.
struct AzmMark: View {
    var size: CGFloat
    var body: some View {
        Image("AzmMark").renderingMode(.template).resizable().scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
