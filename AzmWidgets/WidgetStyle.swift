import SwiftUI

/// Azm's look inside widgets: the same morning wash, faces and teal, without the app's Kit.
enum WS {
    static let teal = Color(red: 0.169, green: 0.682, blue: 0.557)        // #2BAE8E
    static let tealDeep = Color(red: 0.078, green: 0.514, blue: 0.416)    // #14836A
    static let coral = Color(red: 0.941, green: 0.522, blue: 0.400)       // #F08566
    static let amber = Color(red: 0.945, green: 0.635, blue: 0.235)
    static let lilac = Color(red: 0.604, green: 0.541, blue: 0.941)
    static let ink = Color(light: 0x16302A, dark: 0xEDF5F1)
    static let muted = Color(light: 0x5F6F69, dark: 0x94A59F)
    static let track = Color(light: 0xEAE4DA, dark: 0x26312D)
    static let card = Color(light: 0xFFFCF7, dark: 0x18221F)

    static func wash(_ scheme: ColorScheme) -> LinearGradient {
        scheme == .dark
            ? LinearGradient(colors: [Color(hex: 0x10241F), Color(hex: 0x111614), Color(hex: 0x2A1B15)], startPoint: .topLeading, endPoint: .bottomTrailing)
            : LinearGradient(colors: [Color(hex: 0xD2EDE3), Color(hex: 0xF6F0E7), Color(hex: 0xF8D9C4)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Small accent text: deep teal on the light wash, the lighter teal on the dark one.
    static func accent(_ scheme: ColorScheme) -> Color { scheme == .dark ? teal : tealDeep }

    static func display(_ size: CGFloat, ar: Bool) -> Font {
        .custom(ar ? "thmanyahserifdisplay-Bold" : "ReadexPro-SemiBold", size: size)
    }
    static func body(_ size: CGFloat, ar: Bool, bold: Bool = false) -> Font {
        .custom(ar ? (bold ? "ElMessiri-SemiBold" : "ElMessiri-Regular") : (bold ? "ReadexPro-SemiBold" : "ReadexPro-Regular"), size: size)
    }
    static func number(_ size: CGFloat) -> Font { .custom("ReadexPro-SemiBold", size: size) }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}

/// The day's ring with its percent, drawn from twelve o'clock clockwise in both languages.
struct WRing: View {
    var progress: Double
    var line: CGFloat = 7
    var showsLabel = true
    var body: some View {
        ZStack {
            Circle().stroke(WS.track, lineWidth: line)
            Circle().trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(WS.teal, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if showsLabel {
                Text(verbatim: "\(Int((progress * 100).rounded()))%")
                    .font(WS.number(13)).foregroundStyle(WS.ink)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding(line / 2)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The week as seven slim bars, Sunday first, left to right, today in teal.
struct WWeek: View {
    var s: WidgetSnapshot
    var height: CGFloat = 34
    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 3) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(WS.track.opacity(0.8)).frame(width: 6, height: height)
                        Capsule().fill(i == s.todayIndex ? WS.teal : (s.trained[safe: i] == true ? WS.teal.opacity(0.4) : Color.clear))
                            .frame(width: 6, height: max(6, height * CGFloat(s.week[safe: i] ?? 0)))
                    }
                    Text(s.weekLetters[safe: i] ?? "")
                        .font(WS.body(9, ar: s.arabic, bold: i == s.todayIndex))
                        .foregroundStyle(i == s.todayIndex ? WS.tealDeep : WS.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
