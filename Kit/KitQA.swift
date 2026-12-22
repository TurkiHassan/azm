import SwiftUI
import UIKit

/// Review harness. The shipping target is iPhone; the same code built for Mac
/// Catalyst pins its window to an iPhone point grid so screenshots match.
///   -page <name>   open a screen directly
///   -lang ar|en    language
///   -scheme dark|light
///   -width 320     Display Zoom width (the owner's phone)
///   -height 1400   taller window for reviewing a whole scroll in one capture
enum QA {
    static func value(_ flag: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: flag), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    static func flag(_ f: String) -> Bool { ProcessInfo.processInfo.arguments.contains(f) }
    static var page: String? { value("-page") }
    static var appearance: String? {
        guard let v = value("-scheme") else { return nil }
        switch v.lowercased() {
        case "prostyle": return "proStyle"
        case "dark": return "dark"
        case "light": return "light"
        default: return nil
        }
    }
    static var scheme: ColorScheme? {
        switch appearance {
        case "dark", "proStyle": .dark
        case "light": .light
        default: nil
        }
    }
    /// Stand-ins for the notch and home indicator in the Mac window.
    static var top: CGFloat {
        #if targetEnvironment(macCatalyst)
        47
        #else
        0
        #endif
    }
    static var bottom: CGFloat {
        #if targetEnvironment(macCatalyst)
        20
        #else
        0
        #endif
    }
}

private struct QAPin: ViewModifier {
    func body(content: Content) -> some View {
        #if targetEnvironment(macCatalyst)
        content.onAppear {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
            let w = QA.value("-width").flatMap(Double.init) ?? 390
            let h = QA.value("-height").flatMap(Double.init) ?? (w == 320 ? 693 : 844)
            let size = CGSize(width: w, height: h + 28)
            scene.sizeRestrictions?.minimumSize = size
            scene.sizeRestrictions?.maximumSize = size
            scene.titlebar?.titleVisibility = .hidden
        }
        #else
        content
        #endif
    }
}

extension View {
    func qaPin() -> some View { modifier(QAPin()) }
    /// Safe-area stand-in for the Mac review window.
    func qaInsets() -> some View {
        padding(.top, QA.top).padding(.bottom, QA.bottom)
    }
}
