import ImageIO
import SwiftUI
import UIKit

/// Bundled photos, decoded once at no more than `maxPixels` on their long side and kept in a
/// bounded, thread-safe cache. `prewarm` decodes a list off the main thread after launch, so
/// the first visit to Home or the workout list doesn't decode full-size JPEGs mid-layout.
enum Pictures {
    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.totalCostLimit = 96 * 1024 * 1024   // decoded bytes
        return c
    }()
    private static let maxPixels = 1200

    static func ui(_ name: String) -> UIImage? {
        if let c = cache.object(forKey: name as NSString) { return c }
        let url = ["jpg", "png", "jpeg"].lazy.compactMap { Bundle.main.url(forResource: name, withExtension: $0) }.first
        guard let url, let img = decode(url) else { return nil }
        cache.setObject(img, forKey: name as NSString, cost: Int(img.size.width * img.size.height * img.scale * img.scale * 4))
        return img
    }

    /// Decodes the named pictures in the background.
    static func prewarm(_ names: [String]) {
        Task.detached(priority: .utility) { for n in Set(names) { _ = ui(n) } }
    }

    private static func decode(_ url: URL) -> UIImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,   // decode now, not on first draw
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// A bundled photo or render, filled into its frame. Falls back to a tone.
struct Picture: View {
    let name: String
    var fill = true
    var fallback: Color = .gray.opacity(0.25)
    var body: some View {
        if let img = Pictures.ui(name) {
            Image(uiImage: img).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
        } else {
            Rectangle().fill(fallback)
        }
    }
}

extension Font {
    /// Custom face that scales with Dynamic Type.
    static func face(_ name: String, _ size: CGFloat, _ style: Font.TextStyle = .body) -> Font {
        .custom(name, size: size, relativeTo: style)
    }
}

extension Color {
    init(hex: UInt32, _ alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: alpha)
    }
}

extension UIColor {
    convenience init(hex: UInt32, _ alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// An honest notice: describes what happened, and says so when it is a demo.
@MainActor
final class Notice: ObservableObject {
    static let shared = Notice()
    @Published var text: String?
    private var task: Task<Void, Never>?
    func show(_ t: String, cue: Cue = .tap) {
        Feedback.play(cue)
        withAnimation(Motion.bouncy) { text = t }
        UIAccessibility.post(notification: .announcement, argument: t)
        task?.cancel()
        task = Task { try? await Task.sleep(for: .seconds(2.4)); withAnimation(Motion.exit) { text = nil } }
    }
}

struct NoticeHost: ViewModifier {
    @ObservedObject var notice = Notice.shared
    var background: Color
    var foreground: Color
    var font: Font
    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let t = notice.text {
                Text(t).font(font).foregroundStyle(foreground)
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(background, in: Capsule())
                    .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
                    .padding(.top, QA.top + 8)
                    .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
            }
        }
    }
}

extension View {
    func noticeHost(background: Color, foreground: Color, font: Font) -> some View {
        modifier(NoticeHost(background: background, foreground: foreground, font: font))
    }
}
