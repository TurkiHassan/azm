import SwiftUI

/// Square cover art with a soft placeholder while it loads.
struct Artwork: View {
    var url: URL?
    var size: CGFloat
    var radius: CGFloat = 14
    /// A bundled cover that replaces the show's own (see `PodcastCovers`).
    var local: String? = nil

    var body: some View {
        Group {
            if let local {
                Picture(name: local)
            } else {
                remote
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.black.opacity(0.06), lineWidth: 0.5))
        .accessibilityHidden(true)
    }

    private var remote: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.25))) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                ZStack {
                    AzmColor.lilacSoft
                    Image(systemName: "waveform")
                        .font(.system(size: size * 0.3, weight: .medium))
                        .foregroundStyle(AzmColor.lilac)
                }
            }
        }
    }
}

enum PodcastFormat {
    static func duration(_ seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60
        if h > 0 { return T("\(h) س \(m) د", "\(h)h \(m)m") }
        return T("\(max(m, 1)) د", "\(max(m, 1)) min")
    }

    static func clock(_ seconds: Double) -> String {
        guard seconds.isFinite else { return "0:00" }
        let s = Int(seconds), h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }

    static var date: DateFormatter { LangFormatters.date("d MMM yyyy") }
}
