import SwiftUI

/// A club crest from the database's `*_logo` URL, or the club's first letter on a colour
/// picked from its name, so a missing crest still looks deliberate.
struct TeamBadge: View {
    var name: String
    var logo: String?
    var size: CGFloat = 40

    var body: some View {
        Group {
            if let logo, let url = URL(string: logo) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFit()
                    } else {
                        monogram
                    }
                }
            } else {
                monogram
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var monogram: some View {
        Circle()
            .fill(tint.gradient)
            .overlay {
                Text(initial)
                    .font(AzmFont.body(size * 0.42, .bold))
                    .foregroundStyle(.white)
            }
            .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 1.5))
    }

    /// "الهلال" → "ه": skip the Arabic article so clubs don't all read "ا".
    private var initial: String {
        var s = name.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("ال"), s.count > 2 { s.removeFirst(2) }
        return String(s.first ?? "•")
    }

    private var tint: Color {
        let palette: [UInt32] = [0x14836A, 0x2F5BD3, 0x5B2A86, 0xE0474C, 0xE0A526, 0x1F8FBF, 0x7A5A3C, 0x2BAE8E]
        let sum = name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return Color(hex: palette[sum % palette.count])
    }
}
